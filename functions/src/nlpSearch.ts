/**
 * Natural-language search.
 * 1. Send query to Gemini with a strict JSON schema prompt.
 * 2. Parse the structured filter object.
 * 3. Apply filters across all dishes (collectionGroup) and return matched dish ids.
 *
 * Gemini key is stored as a Cloud Functions secret. Set it via:
 *   firebase functions:secrets:set GEMINI_KEY
 */
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { getFirestore } from "firebase-admin/firestore";
import { GoogleGenerativeAI } from "@google/generative-ai";

const GEMINI_KEY = defineSecret("GEMINI_KEY");

const SYSTEM_PROMPT = `You are a food-search filter extractor. Given a user query, output ONLY valid JSON matching this schema:
{
  "cuisine":   string | null,
  "dietary":   string[],
  "price_max": number | null,
  "price_min": number | null,
  "spicy":     boolean | null,
  "popular":   boolean | null,
  "near_me":   boolean | null,
  "free_text": string | null
}
Allowed dietary values: "vegetarian","vegan","gluten_free","halal","keto","dairy_free".
Allowed cuisines: "indian","pakistani","japanese","chinese","italian","mexican","american","desi","fast_food".
Examples:
Q: "Something spicy and vegetarian under 500"
A: {"cuisine":null,"dietary":["vegetarian"],"price_max":500,"price_min":null,"spicy":true,"popular":null,"near_me":null,"free_text":null}
Q: "What's popular near me right now"
A: {"cuisine":null,"dietary":[],"price_max":null,"price_min":null,"spicy":null,"popular":true,"near_me":true,"free_text":null}
Q: "I want sushi but I'm gluten-free"
A: {"cuisine":"japanese","dietary":["gluten_free"],"price_max":null,"price_min":null,"spicy":null,"popular":null,"near_me":null,"free_text":"sushi"}
Output JSON only.`;

interface Filter {
  cuisine: string | null;
  dietary: string[];
  price_max: number | null;
  price_min: number | null;
  spicy: boolean | null;
  popular: boolean | null;
  near_me: boolean | null;
  free_text: string | null;
}

const POPULAR_THRESHOLD = 50;

function fallbackFilter(query: string): Filter {
  const q = query.toLowerCase();
  const dietary: string[] = [];
  if (q.includes("vegetarian") || q.includes("veg ")) dietary.push("vegetarian");
  if (q.includes("vegan")) dietary.push("vegan");
  if (q.includes("gluten")) dietary.push("gluten_free");
  if (q.includes("halal")) dietary.push("halal");
  const m = q.match(/under\s+(\d+)/) || q.match(/below\s+(\d+)/);
  return {
    cuisine: null,
    dietary,
    price_max: m ? Number(m[1]) : null,
    price_min: null,
    spicy: q.includes("spicy") || q.includes("hot") ? true : null,
    popular: q.includes("popular") || q.includes("trending") ? true : null,
    near_me: q.includes("near me") || q.includes("nearby") ? true : null,
    free_text: q,
  };
}

async function extractFilter(query: string): Promise<Filter> {
  const key = GEMINI_KEY.value();
  if (!key) {
    console.warn("GEMINI_KEY secret missing; using fallback filter.");
    return fallbackFilter(query);
  }
  try {
    const genAI = new GoogleGenerativeAI(key);
    const model = genAI.getGenerativeModel({
      model: "gemini-1.5-flash",
      generationConfig: { responseMimeType: "application/json", temperature: 0.1 },
      systemInstruction: SYSTEM_PROMPT,
    });
    const r = await model.generateContent(`Q: "${query}"\nA:`);
    const text = r.response.text();
    return JSON.parse(text) as Filter;
  } catch (e) {
    console.error("Gemini extraction failed, using fallback:", e);
    return fallbackFilter(query);
  }
}

function applyFilter(dishes: any[], f: Filter): any[] {
  return dishes.filter((d) => {
    if (f.cuisine && (d.cuisine ?? "").toLowerCase() !== f.cuisine.toLowerCase()) return false;
    if (f.dietary?.length) {
      const dd: string[] = (d.dietary ?? []).map((s: string) => s.toLowerCase());
      if (!f.dietary.every((t) => dd.includes(t.toLowerCase()))) return false;
    }
    if (f.price_max != null && Number(d.price) > f.price_max) return false;
    if (f.price_min != null && Number(d.price) < f.price_min) return false;
    if (f.spicy === true && !d.spicy) return false;
    if (f.popular === true && (d.orderCount ?? 0) < POPULAR_THRESHOLD && d.popular !== true)
      return false;
    if (f.free_text) {
      const q = f.free_text.toLowerCase();
      const haystack = `${d.name ?? ""} ${d.description ?? ""}`.toLowerCase();
      if (!haystack.includes(q)) return false;
    }
    return true;
  });
}

export const nlpSearch = onCall<{ query: string }>(
  { secrets: [GEMINI_KEY] },
  async (req) => {
    const q = (req.data?.query ?? "").trim();
    if (!q) throw new HttpsError("invalid-argument", "Empty query.");
    if (q.length > 200) throw new HttpsError("invalid-argument", "Query too long.");

    const filter = await extractFilter(q);

    const db = getFirestore();
    const allDishes = await db.collectionGroup("dishes").limit(500).get();
    const dishes = allDishes.docs.map((d) => ({
      id: d.id,
      restaurantId: d.ref.parent.parent!.id,
      ...d.data(),
    }));

    const matched = applyFilter(dishes, filter);
    return {
      filter,
      results: matched.slice(0, 30).map((m) => ({ id: m.id, restaurantId: m.restaurantId })),
    };
  }
);

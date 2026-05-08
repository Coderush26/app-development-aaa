/**
 * Natural-language search.
 * 1. Send query to Gemini with a strict JSON schema prompt.
 * 2. Parse the structured filter object.
 * 3. Apply filters across all dishes (collectionGroup) and return matched dish ids.
 *
 * Gemini key is stored as a Cloud Functions secret. Set it via:
 *   firebase functions:secrets:set GEMINI_KEY
 *
 * Response shape (B2 fix exposes degraded flag so the UI can warn):
 *   {
 *     filter:   { ...structured filter... },
 *     results:  [{ id, restaurantId }, ...],
 *     degraded: boolean,        // true means we fell back to regex extractor
 *     reason?:  string          // why Gemini was skipped (only when degraded)
 *   }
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

interface ExtractOutcome {
  filter: Filter;
  degraded: boolean;
  reason?: string;
}

const POPULAR_THRESHOLD = 50;
const MAX_QUERY_LEN = 200;
const MAX_DISH_SCAN = 500;
const MAX_RESULTS = 30;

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

function isFilterShape(x: unknown): x is Filter {
  if (!x || typeof x !== "object") return false;
  const o = x as Record<string, unknown>;
  return (
    (o.cuisine === null || typeof o.cuisine === "string") &&
    Array.isArray(o.dietary) &&
    (o.price_max === null || typeof o.price_max === "number") &&
    (o.price_min === null || typeof o.price_min === "number") &&
    (o.spicy === null || typeof o.spicy === "boolean") &&
    (o.popular === null || typeof o.popular === "boolean") &&
    (o.near_me === null || typeof o.near_me === "boolean") &&
    (o.free_text === null || typeof o.free_text === "string")
  );
}

/// Try a chain of models — newest first — so a deprecated model doesn't
/// silently break NLP search. The Google SDK throws a clear error when a
/// model is no longer available; we catch it and try the next one.
const MODELS_TO_TRY = [
  "gemini-2.0-flash",
  "gemini-2.0-flash-001",
  "gemini-1.5-flash",
  "gemini-1.5-flash-002",
] as const;

async function extractFilter(query: string): Promise<ExtractOutcome> {
  const key = GEMINI_KEY.value();
  if (!key || key.length < 20) {
    console.warn("nlpSearch: GEMINI_KEY missing or invalid -- falling back to regex.");
    return {
      filter: fallbackFilter(query),
      degraded: true,
      reason: "secret-missing",
    };
  }

  const genAI = new GoogleGenerativeAI(key);
  let lastError: unknown;

  for (const modelName of MODELS_TO_TRY) {
    try {
      const model = genAI.getGenerativeModel({
        model: modelName,
        generationConfig: {
          responseMimeType: "application/json",
          temperature: 0.1,
        },
        systemInstruction: SYSTEM_PROMPT,
      });
      const r = await model.generateContent(`Q: "${query}"\nA:`);
      const text = r.response.text();
      let parsed: unknown;
      try {
        parsed = JSON.parse(text);
      } catch (parseErr) {
        console.error(
          `nlpSearch: ${modelName} returned non-JSON: ${text.slice(0, 200)}`,
        );
        lastError = parseErr;
        continue;
      }
      if (!isFilterShape(parsed)) {
        console.error(
          `nlpSearch: ${modelName} returned malformed filter shape:`,
          parsed,
        );
        lastError = new Error("bad-shape");
        continue;
      }
      console.log(`nlpSearch: ${modelName} succeeded for "${query}"`);
      return { filter: parsed, degraded: false };
    } catch (e) {
      lastError = e;
      const msg = e instanceof Error ? e.message : String(e);
      console.error(`nlpSearch: ${modelName} failed: ${msg}`);
    }
  }

  return {
    filter: fallbackFilter(query),
    degraded: true,
    reason:
      lastError instanceof Error
        ? lastError.message.slice(0, 200)
        : "all-models-failed",
  };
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
  { secrets: [GEMINI_KEY], invoker: "public" },
  async (req) => {
    if (!req.auth) throw new HttpsError("unauthenticated", "Sign in required.");
    const q = (req.data?.query ?? "").trim();
    if (!q) throw new HttpsError("invalid-argument", "Empty query.");
    if (q.length > MAX_QUERY_LEN) {
      throw new HttpsError("invalid-argument", `Query too long (max ${MAX_QUERY_LEN}).`);
    }

    const outcome = await extractFilter(q);

    const db = getFirestore();
    const allDishes = await db.collectionGroup("dishes").limit(MAX_DISH_SCAN).get();
    const dishes = allDishes.docs.map((d) => ({
      id: d.id,
      restaurantId: d.ref.parent.parent!.id,
      ...d.data(),
    }));

    const matched = applyFilter(dishes, outcome.filter);
    return {
      filter: outcome.filter,
      degraded: outcome.degraded,
      ...(outcome.reason ? { reason: outcome.reason } : {}),
      results: matched.slice(0, MAX_RESULTS).map((m) => ({
        id: m.id,
        restaurantId: m.restaurantId,
      })),
    };
  },
);

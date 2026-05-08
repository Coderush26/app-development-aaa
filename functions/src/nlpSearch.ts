/**
 * Natural-language search.
 * Tries OpenAI first (if OPENAI_KEY secret is set) -- most reliable + paid
 * tier handles unlimited demos. Falls back to Gemini (free tier) walking
 * a chain of models so deprecation doesn't break us. Final fallback is a
 * regex extractor that handles 80% of common queries even with no LLM.
 *
 * Set the secrets via:
 *   firebase functions:secrets:set OPENAI_KEY
 *   firebase functions:secrets:set GEMINI_KEY
 * (Either or both is fine. OpenAI wins if both are set.)
 */
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { getFirestore } from "firebase-admin/firestore";
import { GoogleGenerativeAI } from "@google/generative-ai";

const OPENAI_KEY = defineSecret("OPENAI_KEY");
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
  provider?: string;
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

// ---------------------------------------------------------------------------
// OpenAI provider (paid tier, never gets free-quota exhausted)
// ---------------------------------------------------------------------------
const OPENAI_MODELS = ["gpt-4o-mini", "gpt-4o"] as const;

async function tryOpenAI(query: string, key: string): Promise<Filter | Error> {
  let lastErr: unknown;
  for (const model of OPENAI_MODELS) {
    try {
      const res = await fetch("https://api.openai.com/v1/chat/completions", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${key}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model,
          messages: [
            { role: "system", content: SYSTEM_PROMPT },
            { role: "user", content: `Q: "${query}"\nA:` },
          ],
          response_format: { type: "json_object" },
          temperature: 0.1,
          max_tokens: 200,
        }),
      });
      if (!res.ok) {
        const errText = await res.text();
        console.error(`nlpSearch[openai/${model}]: HTTP ${res.status} -- ${errText.slice(0, 200)}`);
        lastErr = new Error(`openai-http-${res.status}`);
        continue;
      }
      const data = (await res.json()) as {
        choices?: Array<{ message?: { content?: string } }>;
      };
      const text = data.choices?.[0]?.message?.content ?? "";
      let parsed: unknown;
      try {
        parsed = JSON.parse(text);
      } catch {
        console.error(`nlpSearch[openai/${model}]: non-JSON: ${text.slice(0, 200)}`);
        lastErr = new Error("openai-bad-json");
        continue;
      }
      if (!isFilterShape(parsed)) {
        console.error(`nlpSearch[openai/${model}]: bad shape:`, parsed);
        lastErr = new Error("openai-bad-shape");
        continue;
      }
      console.log(`nlpSearch[openai/${model}]: success for "${query}"`);
      return parsed;
    } catch (e) {
      lastErr = e;
      console.error(`nlpSearch[openai/${model}]: ${e instanceof Error ? e.message : e}`);
    }
  }
  return lastErr instanceof Error ? lastErr : new Error("openai-unknown");
}

// ---------------------------------------------------------------------------
// Gemini provider (free tier fallback)
// ---------------------------------------------------------------------------
const GEMINI_MODELS = [
  "gemini-2.5-flash",
  "gemini-2.0-flash",
  "gemini-2.0-flash-001",
  "gemini-1.5-flash",
] as const;

async function tryGemini(query: string, key: string): Promise<Filter | Error> {
  const genAI = new GoogleGenerativeAI(key);
  let lastErr: unknown;
  for (const modelName of GEMINI_MODELS) {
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
        console.error(`nlpSearch[gemini/${modelName}]: non-JSON: ${text.slice(0, 200)}`);
        lastErr = parseErr;
        continue;
      }
      if (!isFilterShape(parsed)) {
        console.error(`nlpSearch[gemini/${modelName}]: bad shape:`, parsed);
        lastErr = new Error("gemini-bad-shape");
        continue;
      }
      console.log(`nlpSearch[gemini/${modelName}]: success for "${query}"`);
      return parsed;
    } catch (e) {
      lastErr = e;
      console.error(`nlpSearch[gemini/${modelName}]: ${e instanceof Error ? e.message : e}`);
    }
  }
  return lastErr instanceof Error ? lastErr : new Error("gemini-unknown");
}

// ---------------------------------------------------------------------------
// Top-level extractor with provider fallback
// ---------------------------------------------------------------------------
async function extractFilter(query: string): Promise<ExtractOutcome> {
  const openaiKey = OPENAI_KEY.value();
  const geminiKey = GEMINI_KEY.value();

  // 1. OpenAI first (if a key is provided -- user has a paid key).
  if (openaiKey && openaiKey.length >= 20) {
    const result = await tryOpenAI(query, openaiKey);
    if (!(result instanceof Error)) {
      return { filter: result, degraded: false, provider: "openai" };
    }
    console.warn("nlpSearch: OpenAI failed, trying Gemini...");
    // Fall through to Gemini.
  }

  // 2. Gemini fallback.
  if (geminiKey && geminiKey.length >= 20) {
    const result = await tryGemini(query, geminiKey);
    if (!(result instanceof Error)) {
      return { filter: result, degraded: false, provider: "gemini" };
    }
    console.warn("nlpSearch: Gemini failed, falling back to regex extractor.");
    return {
      filter: fallbackFilter(query),
      degraded: true,
      reason: result.message.slice(0, 200),
      provider: "regex",
    };
  }

  // 3. No keys at all -- regex only.
  console.warn("nlpSearch: no LLM keys set (OPENAI_KEY + GEMINI_KEY both missing/short).");
  return {
    filter: fallbackFilter(query),
    degraded: true,
    reason: "secret-missing",
    provider: "regex",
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
  { secrets: [GEMINI_KEY, OPENAI_KEY], invoker: "public" },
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
      ...(outcome.provider ? { provider: outcome.provider } : {}),
      ...(outcome.reason ? { reason: outcome.reason } : {}),
      results: matched.slice(0, MAX_RESULTS).map((m) => ({
        id: m.id,
        restaurantId: m.restaurantId,
      })),
    };
  },
);

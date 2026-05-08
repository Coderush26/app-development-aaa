/**
 * One-shot seed script. Run from your local machine (not as a Cloud Function):
 *   1. Download a service account JSON from
 *      Firebase console -> Project settings -> Service accounts -> Generate new private key.
 *   2. Save it as functions/service-account.json (gitignored).
 *   3. cd functions && npm run build
 *   4. node lib/seed.js
 *
 * What it creates:
 *   - 2 Auth users: customer@demo.com / Demo!2026, owner@demo.com / Demo!2026
 *   - users/{uid}        x 2  (role + restaurantId for owner)
 *   - restaurants/demo-rest
 *   - restaurants/demo-rest/dishes/{d1..d6}
 *   - couriers/{c1..c5}
 *
 * Idempotent: re-running updates existing docs and ignores "already exists" auth errors.
 *
 * VIDEOS:
 *   The dish videoUrl values below are bundled-asset paths (assets/videos/d1.mp4 etc).
 *   The Flutter DishVideoTile auto-detects whether the value starts with "http" (network)
 *   or not (asset). Drop your six MP4s into app/assets/videos/ before building, OR
 *   replace the strings here with public URLs (Pixabay direct CDN, Supabase Storage, ...).
 */

import * as path from "path";
import { initializeApp, cert } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";

const SERVICE_ACCOUNT = path.resolve(__dirname, "../service-account.json");

initializeApp({ credential: cert(SERVICE_ACCOUNT) });

const auth = getAuth();
const db = getFirestore();

async function ensureUser(email: string, password: string, displayName: string) {
  try {
    const u = await auth.getUserByEmail(email);
    return u.uid;
  } catch {
    const created = await auth.createUser({ email, password, displayName });
    return created.uid;
  }
}

const RESTAURANT_LOCATION = { lat: 24.8607, lng: 67.0011 }; // Karachi
const DEFAULT_CUSTOMER_DROPOFF = { lat: 24.8745, lng: 67.0250 };

const DISHES = [
  {
    id: "d1",
    name: "Spicy Chicken Karahi",
    price: 850,
    description: "Karachi-style spicy chicken karahi with green chillies and naan.",
    cuisine: "pakistani",
    dietary: ["halal"],
    spicy: true,
    popular: true,
    orderCount: 312,
    videoUrl: "assets/videos/d1.mp4",
  },
  {
    id: "d2",
    name: "Veggie Biryani",
    price: 450,
    description: "Aromatic basmati rice with mixed vegetables, mint, and saffron.",
    cuisine: "pakistani",
    dietary: ["vegetarian", "halal"],
    spicy: true,
    popular: true,
    orderCount: 240,
    videoUrl: "assets/videos/d2.mp4",
  },
  {
    id: "d3",
    name: "Sushi Platter (Gluten-Free)",
    price: 1200,
    description: "Salmon nigiri, tuna sashimi, avocado roll. Tamari soy sauce on the side.",
    cuisine: "japanese",
    dietary: ["gluten_free"],
    spicy: false,
    popular: false,
    orderCount: 64,
    videoUrl: "assets/videos/d3.mp4",
  },
  {
    id: "d4",
    name: "Margherita Pizza",
    price: 900,
    description: "Wood-fired thin crust, San Marzano tomatoes, fresh mozzarella, basil.",
    cuisine: "italian",
    dietary: ["vegetarian"],
    spicy: false,
    popular: true,
    orderCount: 198,
    videoUrl: "assets/videos/d4.mp4",
  },
  {
    id: "d5",
    name: "Vegan Buddha Bowl",
    price: 650,
    description: "Quinoa, roasted chickpeas, kale, tahini drizzle, pomegranate.",
    cuisine: "american",
    dietary: ["vegan", "vegetarian", "gluten_free"],
    spicy: false,
    popular: false,
    orderCount: 22,
    videoUrl: "assets/videos/d5.mp4",
  },
  {
    id: "d6",
    name: "Beef Tacos al Pastor",
    price: 700,
    description: "Three soft corn tacos, marinated beef, pineapple, cilantro, lime.",
    cuisine: "mexican",
    dietary: ["halal"],
    spicy: true,
    popular: true,
    orderCount: 154,
    videoUrl: "assets/videos/d6.mp4",
  },
] as const;

const COURIERS = [
  { id: "c1", name: "Asad",   vehicle: "Bike" },
  { id: "c2", name: "Bilal",  vehicle: "Bike" },
  { id: "c3", name: "Faisal", vehicle: "Scooter" },
  { id: "c4", name: "Hira",   vehicle: "Bike" },
  { id: "c5", name: "Zain",   vehicle: "Car" },
];

async function main() {
  // ---- Auth users
  const customerUid = await ensureUser("customer@demo.com", "Demo!2026", "Demo Customer");
  const ownerUid    = await ensureUser("owner@demo.com",    "Demo!2026", "Demo Owner");
  console.log(`auth: customerUid=${customerUid} ownerUid=${ownerUid}`);

  // ---- users/{uid}
  await db.doc(`users/${customerUid}`).set(
    {
      role: "customer",
      name: "Demo Customer",
      addresses: [
        { label: "Home", point: DEFAULT_CUSTOMER_DROPOFF, line: "Demo Address" },
      ],
    },
    { merge: true }
  );
  await db.doc(`users/${ownerUid}`).set(
    { role: "owner", name: "Demo Owner", restaurantId: "demo-rest" },
    { merge: true }
  );

  // ---- restaurants/demo-rest
  await db.doc("restaurants/demo-rest").set(
    {
      ownerId: ownerUid,
      name: "Demo Diner",
      location: RESTAURANT_LOCATION,
      coverImage: "REPLACE_WITH_PUBLIC_COVER_IMAGE_URL",
      description: "Demo restaurant for Code Rush 2026.",
    },
    { merge: true }
  );

  // ---- dishes
  for (const d of DISHES) {
    await db.doc(`restaurants/demo-rest/dishes/${d.id}`).set(
      { ...d, restaurantId: "demo-rest" },
      { merge: true }
    );
  }

  // ---- couriers
  for (const c of COURIERS) {
    await db.doc(`couriers/${c.id}`).set(c, { merge: true });
  }

  console.log("seed: complete.");
}

main().catch((e) => {
  console.error("seed failed:", e);
  process.exit(1);
});

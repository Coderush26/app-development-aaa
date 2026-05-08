/**
 * createUserProfile -- callable invoked from the signup screen right after
 * FirebaseAuth.createUserWithEmailAndPassword has created the auth user.
 * Creates `users/{uid}` (and, for owners, a fresh `restaurants/{auto-id}`
 * doc) using the admin SDK so the strict firestore.rules can stay
 * `allow create: if false` for clients.
 *
 * Idempotent on the user doc -- calling twice returns the existing config
 * rather than failing, so a flaky network on signup doesn't lock the user
 * out.
 */
import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

interface GeoPtIn { lat: number; lng: number; }
interface CreateIn {
  role: "customer" | "owner";
  name: string;
  // Only for role === 'owner'
  restaurantName?: string;
  // Customer: home address. Owner: restaurant location. Required for both.
  location: GeoPtIn;
}

const NAME_MAX = 60;
const RESTAURANT_NAME_MAX = 60;

function isFiniteLatLng(v: unknown): v is GeoPtIn {
  if (!v || typeof v !== "object") return false;
  const o = v as Record<string, unknown>;
  return (
    typeof o.lat === "number" && Number.isFinite(o.lat) && Math.abs(o.lat) <= 90 &&
    typeof o.lng === "number" && Number.isFinite(o.lng) && Math.abs(o.lng) <= 180
  );
}

export const createUserProfile = onCall<CreateIn>(
  { invoker: "public" },
  async (req) => {
    const uid = req.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
    const data = req.data ?? ({} as CreateIn);

    // ---- Validate input
    if (data.role !== "customer" && data.role !== "owner") {
      throw new HttpsError("invalid-argument", "role must be 'customer' or 'owner'.");
    }
    const name = (data.name ?? "").trim();
    if (name.length === 0 || name.length > NAME_MAX) {
      throw new HttpsError("invalid-argument", `name required (1-${NAME_MAX} chars).`);
    }
    if (!isFiniteLatLng(data.location)) {
      throw new HttpsError("invalid-argument", "location { lat, lng } required.");
    }
    let restaurantName: string | undefined;
    if (data.role === "owner") {
      restaurantName = (data.restaurantName ?? "").trim();
      if (!restaurantName || restaurantName.length > RESTAURANT_NAME_MAX) {
        throw new HttpsError(
          "invalid-argument",
          `restaurantName required for owner (1-${RESTAURANT_NAME_MAX} chars).`,
        );
      }
    }

    const db = getFirestore();
    const userRef = db.doc(`users/${uid}`);

    // Idempotent: if profile already exists, return its current shape.
    const existing = await userRef.get();
    if (existing.exists) {
      const x = existing.data()!;
      return {
        ok: true,
        alreadyExisted: true,
        role: x.role,
        restaurantId: x.restaurantId ?? null,
      };
    }

    if (data.role === "owner") {
      // Atomically write restaurant + user doc so we never have a half-set-up owner.
      const restRef = db.collection("restaurants").doc();
      const batch = db.batch();
      batch.set(restRef, {
        ownerId: uid,
        name: restaurantName!,
        location: { lat: data.location.lat, lng: data.location.lng },
        description: "",
        createdAt: FieldValue.serverTimestamp(),
      });
      batch.set(userRef, {
        role: "owner",
        name,
        restaurantId: restRef.id,
        createdAt: FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return { ok: true, alreadyExisted: false, role: "owner", restaurantId: restRef.id };
    }

    // Customer
    await userRef.set({
      role: "customer",
      name,
      addresses: [
        {
          label: "Home",
          point: { lat: data.location.lat, lng: data.location.lng },
          line: "",
        },
      ],
      createdAt: FieldValue.serverTimestamp(),
    });
    return { ok: true, alreadyExisted: false, role: "customer", restaurantId: null };
  },
);

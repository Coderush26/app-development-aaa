import { HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";

export interface UserDoc { role?: string; restaurantId?: string; name?: string; }

export async function requireUser(uid: string | undefined): Promise<{ uid: string; user: UserDoc }> {
  if (!uid) throw new HttpsError("unauthenticated", "Sign in required.");
  const snap = await getFirestore().doc(`users/${uid}`).get();
  if (!snap.exists) throw new HttpsError("permission-denied", "User profile missing.");
  return { uid, user: snap.data() as UserDoc };
}

export async function requireOwner(uid: string | undefined, restaurantId?: string) {
  const { user } = await requireUser(uid);
  if (user.role !== "owner") throw new HttpsError("permission-denied", "Owner role required.");
  if (restaurantId && user.restaurantId !== restaurantId) {
    throw new HttpsError("permission-denied", "Not your restaurant.");
  }
  return { uid: uid!, user };
}

export async function requireCustomer(uid: string | undefined) {
  const { user } = await requireUser(uid);
  if (user.role !== "customer") throw new HttpsError("permission-denied", "Customer role required.");
  return { uid: uid!, user };
}

import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { requireOwner } from "./utils/auth";

const FLOW = ["pending", "confirmed", "preparing", "ready", "out_for_delivery"] as const;

export const advanceOrder = onCall<{ orderId: string }>({ invoker: "public" }, async (req) => {
  const { orderId } = req.data ?? ({} as any);
  if (!orderId) throw new HttpsError("invalid-argument", "Missing orderId.");

  const db = getFirestore();
  return await db.runTransaction(async (tx) => {
    const oRef = db.doc(`orders/${orderId}`);
    const snap = await tx.get(oRef);
    if (!snap.exists) throw new HttpsError("not-found", "Order not found.");
    const o = snap.data()!;

    await requireOwner(req.auth?.uid, o.restaurantId);

    const i = FLOW.indexOf(o.status);
    if (i < 0)
      throw new HttpsError("failed-precondition", `Cannot advance from ${o.status}.`);
    if (i >= FLOW.length - 1)
      throw new HttpsError("failed-precondition", `Order is already ${o.status}.`);

    const next = FLOW[i + 1];
    const patch: Record<string, unknown> = {
      status: next,
      updatedAt: FieldValue.serverTimestamp(),
    };

    if (next === "out_for_delivery") {
      const couriersSnap = await tx.get(db.collection("couriers").limit(20));
      const courierDocs = couriersSnap.docs;
      if (courierDocs.length === 0)
        throw new HttpsError("failed-precondition", "No couriers seeded.");
      const c = courierDocs[Math.floor(Math.random() * courierDocs.length)].data();
      patch.dispatchedAt = FieldValue.serverTimestamp();
      patch.courierPos = o.pickup;
      patch.courierName = c.name ?? "Courier";
      patch.courierVehicle = c.vehicle ?? "Bike";
    }

    tx.update(oRef, patch);
    return { status: next };
  });
});

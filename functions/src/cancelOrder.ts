import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { requireUser } from "./utils/auth";

const CANCELABLE = new Set(["pending", "confirmed", "preparing", "ready"]);

export const cancelOrder = onCall<{ orderId: string }>({ invoker: "public" }, async (req) => {
  const { orderId } = req.data ?? ({} as any);
  if (!orderId) throw new HttpsError("invalid-argument", "Missing orderId.");

  const { uid } = await requireUser(req.auth?.uid);
  const db = getFirestore();

  return await db.runTransaction(async (tx) => {
    const oRef = db.doc(`orders/${orderId}`);
    const snap = await tx.get(oRef);
    if (!snap.exists) throw new HttpsError("not-found", "Order not found.");
    const o = snap.data()!;

    const isCustomerOwner = o.customerId === uid;
    // M1 fix: source-of-truth for "owner of this restaurant" is the restaurant
    // doc's ownerId, mirroring firestore.rules. Avoids drift if the user doc's
    // restaurantId is ever wrong.
    let isOwnerOf = false;
    if (o.restaurantId) {
      const restSnap = await tx.get(db.doc(`restaurants/${o.restaurantId}`));
      isOwnerOf = restSnap.exists && (restSnap.data()?.ownerId === uid);
    }

    if (!isCustomerOwner && !isOwnerOf) {
      throw new HttpsError("permission-denied", "Cannot cancel this order.");
    }
    if (!CANCELABLE.has(o.status)) {
      throw new HttpsError("failed-precondition", `Cannot cancel from ${o.status}.`);
    }
    // Per spec: customer can cancel ONLY while pending.
    if (isCustomerOwner && !isOwnerOf && o.status !== "pending") {
      throw new HttpsError(
        "permission-denied",
        "Customer can only cancel pending orders.",
      );
    }

    tx.update(oRef, {
      status: "cancelled",
      updatedAt: FieldValue.serverTimestamp(),
      cancelledBy: isOwnerOf ? "owner" : "customer",
    });
    return { status: "cancelled" };
  });
});

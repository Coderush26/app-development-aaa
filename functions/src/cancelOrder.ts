import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { requireUser } from "./utils/auth";

const CANCELABLE = new Set(["pending", "confirmed", "preparing", "ready"]);

export const cancelOrder = onCall<{ orderId: string }>(async (req) => {
  const { orderId } = req.data ?? ({} as any);
  if (!orderId) throw new HttpsError("invalid-argument", "Missing orderId.");

  const { uid, user } = await requireUser(req.auth?.uid);
  const db = getFirestore();

  return await db.runTransaction(async (tx) => {
    const oRef = db.doc(`orders/${orderId}`);
    const snap = await tx.get(oRef);
    if (!snap.exists) throw new HttpsError("not-found", "Order not found.");
    const o = snap.data()!;

    const isCustomerOwner = o.customerId === uid;
    const isOwnerOf =
      user.role === "owner" && user.restaurantId === o.restaurantId;

    if (!isCustomerOwner && !isOwnerOf)
      throw new HttpsError("permission-denied", "Cannot cancel this order.");
    if (!CANCELABLE.has(o.status))
      throw new HttpsError("failed-precondition", `Cannot cancel from ${o.status}.`);
    // Per spec: customer can cancel ONLY while pending.
    if (isCustomerOwner && !isOwnerOf && o.status !== "pending")
      throw new HttpsError("permission-denied", "Customer can only cancel pending orders.");

    tx.update(oRef, {
      status: "cancelled",
      updatedAt: FieldValue.serverTimestamp(),
      cancelledBy: isCustomerOwner ? "customer" : "owner",
    });
    return { status: "cancelled" };
  });
});

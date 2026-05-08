/**
 * Firestore-trigger Cloud Function: when an order's status changes, push
 * a FCM notification to the customer's device.
 *
 * Reads users/{customerId}.fcmToken (set by the Flutter app on sign-in).
 * Silently no-ops if the token is missing or the user has signed out.
 */
import { onDocumentUpdated } from "firebase-functions/v2/firestore";
import { getFirestore } from "firebase-admin/firestore";
import { getMessaging } from "firebase-admin/messaging";

const TITLES: Record<string, string> = {
  confirmed: "Order confirmed",
  preparing: "Your food is being prepared",
  ready: "Your food is ready",
  out_for_delivery: "Your courier is on the way",
  delivered: "Delivered — enjoy!",
  cancelled: "Order cancelled",
};

function bodyFor(status: string, restaurantName: string): string {
  switch (status) {
    case "confirmed":
      return `${restaurantName} accepted your order.`;
    case "preparing":
      return `${restaurantName} started cooking your order.`;
    case "ready":
      return `Your order at ${restaurantName} is ready.`;
    case "out_for_delivery":
      return `A courier from ${restaurantName} is bringing your food now.`;
    case "delivered":
      return `Your order from ${restaurantName} arrived.`;
    case "cancelled":
      return `Your ${restaurantName} order was cancelled.`;
    default:
      return "Order updated";
  }
}

export const onOrderStatusChange = onDocumentUpdated(
  "orders/{orderId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (!before || !after) return;
    if (before.status === after.status) return;

    const customerId = after.customerId as string | undefined;
    if (!customerId) return;

    const userSnap = await getFirestore().doc(`users/${customerId}`).get();
    const token = userSnap.data()?.fcmToken as string | undefined;
    if (!token) {
      console.log(`onOrderStatusChange: no FCM token for ${customerId}`);
      return;
    }

    const status = after.status as string;
    const title = TITLES[status];
    if (!title) return;
    const restaurantName =
      (after.restaurantName as string | undefined) ?? "the restaurant";
    const body = bodyFor(status, restaurantName);

    try {
      await getMessaging().send({
        token,
        notification: { title, body },
        data: {
          orderId: event.params.orderId,
          status,
        },
        android: {
          priority: "high",
          notification: {
            channelId: "order_updates",
            sound: "default",
          },
        },
      });
      console.log(`onOrderStatusChange: FCM sent (${status}) to ${customerId}`);
    } catch (e) {
      // Token may be expired/invalid — log and clear it from the user doc
      // so we don't keep retrying.
      const msg = e instanceof Error ? e.message : String(e);
      console.error(`onOrderStatusChange: FCM send failed: ${msg}`);
      if (msg.includes("registration-token-not-registered")) {
        await getFirestore()
          .doc(`users/${customerId}`)
          .update({ fcmToken: null })
          .catch(() => undefined);
      }
    }
  },
);

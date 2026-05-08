import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { requireCustomer } from "./utils/auth";

interface ItemIn { dishId: string; qty: number; }
interface PlaceIn {
  restaurantId: string;
  items: ItemIn[];
  dropoff: { lat: number; lng: number };
}

const DELIVERY_FEE = 50;
const SERVICE_PCT = 0.05;

export const placeOrder = onCall<PlaceIn>(async (req) => {
  const { uid, user } = await requireCustomer(req.auth?.uid);
  const { restaurantId, items, dropoff } = req.data ?? ({} as PlaceIn);

  if (!restaurantId || !Array.isArray(items) || items.length === 0)
    throw new HttpsError("invalid-argument", "Missing restaurantId or items.");
  if (!dropoff || typeof dropoff.lat !== "number" || typeof dropoff.lng !== "number")
    throw new HttpsError("invalid-argument", "Missing dropoff coordinates.");
  if (items.some((i) => !i.dishId || !Number.isInteger(i.qty) || i.qty <= 0))
    throw new HttpsError("invalid-argument", "Each item needs dishId and positive integer qty.");

  const db = getFirestore();
  const restRef = db.doc(`restaurants/${restaurantId}`);
  const restSnap = await restRef.get();
  if (!restSnap.exists) throw new HttpsError("not-found", "Restaurant not found.");
  const rest = restSnap.data()!;

  // Re-fetch dish prices server-side; never trust client totals.
  const dishSnaps = await Promise.all(
    items.map((i) => restRef.collection("dishes").doc(i.dishId).get())
  );
  const orderItems = dishSnaps.map((d, i) => {
    if (!d.exists) throw new HttpsError("not-found", `Dish ${items[i].dishId} not found.`);
    const x = d.data()!;
    return {
      dishId: d.id,
      name: x.name,
      qty: items[i].qty,
      unitPrice: Number(x.price),
    };
  });

  const subtotal = orderItems.reduce((s, it) => s + it.qty * it.unitPrice, 0);
  const serviceFee = Math.round(subtotal * SERVICE_PCT);
  const total = subtotal + DELIVERY_FEE + serviceFee;

  const orderRef = db.collection("orders").doc();
  await orderRef.set({
    customerId: uid,
    customerName: user.name ?? "Customer",
    restaurantId,
    restaurantName: rest.name,
    items: orderItems,
    subtotal,
    deliveryFee: DELIVERY_FEE,
    serviceFee,
    total,
    status: "pending",
    pickup: rest.location,
    dropoff,
    courierPos: null,
    courierName: null,
    courierVehicle: null,
    simSpeedMps: 50,
    createdAt: FieldValue.serverTimestamp(),
    updatedAt: FieldValue.serverTimestamp(),
    dispatchedAt: null,
  });

  return { orderId: orderRef.id, total, subtotal, deliveryFee: DELIVERY_FEE, serviceFee };
});

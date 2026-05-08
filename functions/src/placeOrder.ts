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

// Bounds (B1, I3)
const MAX_ITEMS = 50;
const MAX_QTY_PER_ITEM = 100;

export const placeOrder = onCall<PlaceIn>({ invoker: "public" }, async (req) => {
  const { uid, user } = await requireCustomer(req.auth?.uid);
  const { restaurantId, items, dropoff } = req.data ?? ({} as PlaceIn);

  // ---- Input shape ----
  if (!restaurantId || typeof restaurantId !== "string") {
    throw new HttpsError("invalid-argument", "Missing restaurantId.");
  }
  if (!Array.isArray(items) || items.length === 0) {
    throw new HttpsError("invalid-argument", "Items required.");
  }
  if (items.length > MAX_ITEMS) {
    throw new HttpsError("invalid-argument", `Cart cannot exceed ${MAX_ITEMS} lines.`);
  }
  if (!dropoff || typeof dropoff.lat !== "number" || typeof dropoff.lng !== "number") {
    throw new HttpsError("invalid-argument", "Missing dropoff coordinates.");
  }
  if (Math.abs(dropoff.lat) > 90 || Math.abs(dropoff.lng) > 180) {
    throw new HttpsError("invalid-argument", "Dropoff out of range.");
  }
  for (const i of items) {
    if (
      !i.dishId ||
      typeof i.dishId !== "string" ||
      !Number.isInteger(i.qty) ||
      i.qty <= 0 ||
      i.qty > MAX_QTY_PER_ITEM
    ) {
      throw new HttpsError(
        "invalid-argument",
        `Each item needs dishId and integer qty 1-${MAX_QTY_PER_ITEM}.`,
      );
    }
  }
  // De-dup dishIds (each dish should appear once)
  const seen = new Set<string>();
  for (const i of items) {
    if (seen.has(i.dishId)) {
      throw new HttpsError("invalid-argument", `Duplicate dishId: ${i.dishId}`);
    }
    seen.add(i.dishId);
  }

  const db = getFirestore();
  const restRef = db.doc(`restaurants/${restaurantId}`);
  const restSnap = await restRef.get();
  if (!restSnap.exists) throw new HttpsError("not-found", "Restaurant not found.");
  const rest = restSnap.data()!;
  if (
    !rest.location ||
    typeof rest.location.lat !== "number" ||
    typeof rest.location.lng !== "number"
  ) {
    throw new HttpsError("failed-precondition", "Restaurant has no location.");
  }

  // ---- Re-fetch dish prices server-side (B1: never trust missing/NaN) ----
  const dishSnaps = await Promise.all(
    items.map((i) => restRef.collection("dishes").doc(i.dishId).get()),
  );
  const orderItems = dishSnaps.map((d, i) => {
    if (!d.exists) {
      throw new HttpsError("not-found", `Dish ${items[i].dishId} not found.`);
    }
    const x = d.data()!;
    if (typeof x.name !== "string" || x.name.length === 0) {
      throw new HttpsError("failed-precondition", `Dish ${d.id} has no name.`);
    }
    if (
      typeof x.price !== "number" ||
      !Number.isFinite(x.price) ||
      x.price < 0
    ) {
      throw new HttpsError("failed-precondition", `Dish ${d.id} has invalid price.`);
    }
    return {
      dishId: d.id,
      name: x.name,
      qty: items[i].qty,
      unitPrice: x.price,
    };
  });

  const subtotal = orderItems.reduce((s, it) => s + it.qty * it.unitPrice, 0);
  if (!Number.isFinite(subtotal) || subtotal <= 0) {
    throw new HttpsError("failed-precondition", "Computed subtotal is invalid.");
  }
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

/**
 * Cloud Functions entrypoint.
 * Region: asia-south1 (Mumbai) for low-latency Pakistan demo.
 * Change setGlobalOptions if your judges are elsewhere.
 */
import { initializeApp } from "firebase-admin/app";
import { setGlobalOptions } from "firebase-functions/v2";

initializeApp();
setGlobalOptions({ region: "asia-south1", maxInstances: 10 });

export { placeOrder } from "./placeOrder";
export { advanceOrder } from "./advanceOrder";
export { cancelOrder } from "./cancelOrder";
export { courierTick } from "./courierTick";
export { nlpSearch } from "./nlpSearch";
export { createUserProfile } from "./createUserProfile";
export { onOrderStatusChange } from "./onOrderStatusChange";

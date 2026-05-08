/**
 * Courier simulator. Runs every 1 minute and internally ticks at 1 Hz for 60 seconds,
 * advancing all out_for_delivery orders. Each tick uses a transaction so a cancellation
 * mid-tick cannot be clobbered.
 */
import { onSchedule } from "firebase-functions/v2/scheduler";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import { stepToward, GeoPt } from "./utils/geo";

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

export const courierTick = onSchedule(
  { schedule: "every 1 minutes", timeoutSeconds: 90, memory: "256MiB" },
  async () => {
    const db = getFirestore();
    for (let t = 0; t < 60; t++) {
      const snap = await db
        .collection("orders")
        .where("status", "==", "out_for_delivery")
        .get();

      if (!snap.empty) {
        await Promise.all(
          snap.docs.map(async (d) => {
            try {
              await db.runTransaction(async (tx) => {
                const fresh = await tx.get(d.ref);
                const cur = fresh.data();
                if (!cur) return;
                if (cur.status !== "out_for_delivery") return; // cancelled mid-tick

                const pos: GeoPt = cur.courierPos ?? cur.pickup;
                const dest: GeoPt = cur.dropoff;
                const speed: number = cur.simSpeedMps ?? 50;
                const moved = stepToward(pos, dest, speed, 1);

                const patch: Record<string, unknown> = {
                  courierPos: moved.pos,
                  updatedAt: FieldValue.serverTimestamp(),
                };
                if (moved.arrived) {
                  patch.status = "delivered";
                  patch.deliveredAt = FieldValue.serverTimestamp();
                }
                tx.update(d.ref, patch);
              });
            } catch (e) {
              console.error(`tick failed for order ${d.id}:`, e);
            }
          })
        );
      }
      if (t < 59) await sleep(1000);
    }
  }
);

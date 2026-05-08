// Equirectangular distance / step utilities for short-range courier simulation.
// Accurate to <1% within ~10 km, plenty for our use case.

export interface GeoPt { lat: number; lng: number; }

const R = 6_371_000; // earth radius (m)
const toRad = (d: number) => (d * Math.PI) / 180;
const toDeg = (r: number) => (r * 180) / Math.PI;

export function distanceMeters(a: GeoPt, b: GeoPt): number {
  const phi1 = toRad(a.lat);
  const phi2 = toRad(b.lat);
  const lam1 = toRad(a.lng);
  const lam2 = toRad(b.lng);
  const dx = (lam2 - lam1) * Math.cos((phi1 + phi2) / 2);
  const dy = phi2 - phi1;
  return R * Math.sqrt(dx * dx + dy * dy);
}

export function bearingDeg(a: GeoPt, b: GeoPt): number {
  const phi1 = toRad(a.lat);
  const phi2 = toRad(b.lat);
  const dLng = toRad(b.lng - a.lng);
  const y = Math.sin(dLng) * Math.cos(phi2);
  const x =
    Math.cos(phi1) * Math.sin(phi2) -
    Math.sin(phi1) * Math.cos(phi2) * Math.cos(dLng);
  return (toDeg(Math.atan2(y, x)) + 360) % 360;
}

export interface Step { pos: GeoPt; arrived: boolean; remainingMeters: number; }

/**
 * Move a point one step toward a destination at a given speed.
 * Clamps at destination, never overshoots.
 */
export function stepToward(pos: GeoPt, dest: GeoPt, speedMps: number, dtSec = 1): Step {
  const remaining = distanceMeters(pos, dest);
  const step = speedMps * dtSec;
  if (step >= remaining) {
    return { pos: dest, arrived: true, remainingMeters: 0 };
  }
  const f = step / remaining;
  return {
    pos: { lat: pos.lat + (dest.lat - pos.lat) * f, lng: pos.lng + (dest.lng - pos.lng) * f },
    arrived: false,
    remainingMeters: remaining - step,
  };
}

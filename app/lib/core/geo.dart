import 'dart:math' as math;

import '../models/geo_pt.dart';

/// Equirectangular distance / step utilities for short-range courier sim.
/// Accurate to <1% under ~10km, plenty for our use case.

const double _earthRadiusMeters = 6371000;

double _toRad(double d) => d * math.pi / 180.0;
double _toDeg(double r) => r * 180.0 / math.pi;

double distanceMeters(GeoPt a, GeoPt b) {
  final phi1 = _toRad(a.lat);
  final phi2 = _toRad(b.lat);
  final lam1 = _toRad(a.lng);
  final lam2 = _toRad(b.lng);
  final dx = (lam2 - lam1) * math.cos((phi1 + phi2) / 2);
  final dy = phi2 - phi1;
  return _earthRadiusMeters * math.sqrt(dx * dx + dy * dy);
}

/// Bearing from a -> b in degrees, 0 = North, clockwise.
double bearingDeg(GeoPt a, GeoPt b) {
  final phi1 = _toRad(a.lat);
  final phi2 = _toRad(b.lat);
  final dLng = _toRad(b.lng - a.lng);
  final y = math.sin(dLng) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(dLng);
  return (_toDeg(math.atan2(y, x)) + 360) % 360;
}

class StepResult {
  final GeoPt pos;
  final bool arrived;
  final double remainingMeters;
  const StepResult({
    required this.pos,
    required this.arrived,
    required this.remainingMeters,
  });
}

/// Move `pos` toward `dest` by `speedMps * dtSec`. Clamps at destination.
StepResult stepToward(GeoPt pos, GeoPt dest, double speedMps,
    {double dtSec = 1.0}) {
  final remaining = distanceMeters(pos, dest);
  final step = speedMps * dtSec;
  if (step >= remaining) {
    return StepResult(pos: dest, arrived: true, remainingMeters: 0);
  }
  final f = step / remaining;
  return StepResult(
    pos: GeoPt(
      pos.lat + (dest.lat - pos.lat) * f,
      pos.lng + (dest.lng - pos.lng) * f,
    ),
    arrived: false,
    remainingMeters: remaining - step,
  );
}

/// Position derived purely from elapsed time -- this is how clients render
/// the courier on Spark plan (no server tick). All clients converge on the
/// same value for a given (dispatchedAt, pickup, dropoff, speedMps, now).
GeoPt currentPosFromTime({
  required GeoPt pickup,
  required GeoPt dropoff,
  required DateTime dispatchedAt,
  required double speedMps,
  DateTime? now,
}) {
  now ??= DateTime.now();
  final elapsed = now.difference(dispatchedAt).inMilliseconds / 1000.0;
  if (elapsed <= 0) return pickup;
  final total = distanceMeters(pickup, dropoff);
  final travelled = (speedMps * elapsed).clamp(0, total).toDouble();
  if (travelled >= total) return dropoff;
  final f = travelled / total;
  return GeoPt(
    pickup.lat + (dropoff.lat - pickup.lat) * f,
    pickup.lng + (dropoff.lng - pickup.lng) * f,
  );
}

/// Seconds until the courier reaches the dropoff. Never negative.
int etaSeconds({
  required GeoPt pickup,
  required GeoPt dropoff,
  required DateTime dispatchedAt,
  required double speedMps,
  DateTime? now,
}) {
  now ??= DateTime.now();
  final total = distanceMeters(pickup, dropoff);
  final elapsed = now.difference(dispatchedAt).inMilliseconds / 1000.0;
  final remaining = total - speedMps * elapsed;
  if (remaining <= 0) return 0;
  return (remaining / speedMps).round();
}

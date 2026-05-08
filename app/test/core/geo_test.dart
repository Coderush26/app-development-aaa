import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/core/geo.dart';
import 'package:food_app/models/geo_pt.dart';

void main() {
  // Two points roughly 1 km apart in Karachi.
  const a = GeoPt(24.8607, 67.0011);
  const b = GeoPt(24.8697, 67.0011); // ~1 km north

  group('distanceMeters', () {
    test('order-symmetric and ~1 km for the test points', () {
      final d1 = distanceMeters(a, b);
      final d2 = distanceMeters(b, a);
      expect(d1, closeTo(d2, 0.001));
      expect(d1, greaterThan(900));
      expect(d1, lessThan(1100));
    });

    test('zero distance for identical points', () {
      expect(distanceMeters(a, a), 0);
    });
  });

  group('stepToward', () {
    test('clamps at destination when step >= remaining', () {
      final r = stepToward(a, b, 1_000_000);
      expect(r.arrived, isTrue);
      expect(r.remainingMeters, 0);
      expect(r.pos.lat, b.lat);
      expect(r.pos.lng, b.lng);
    });

    test('halfway step puts us roughly halfway', () {
      final total = distanceMeters(a, b);
      final r = stepToward(a, b, total / 2);
      expect(r.arrived, isFalse);
      // halfway lat between a and b
      expect(r.pos.lat, closeTo((a.lat + b.lat) / 2, 1e-6));
      expect(r.pos.lng, closeTo(a.lng, 1e-6));
      expect(r.remainingMeters, closeTo(total / 2, 1));
    });
  });

  group('currentPosFromTime', () {
    final now = DateTime(2030, 1, 1, 12, 0, 0);
    test('elapsed=0 returns the pickup', () {
      final p = currentPosFromTime(
        pickup: a,
        dropoff: b,
        dispatchedAt: now,
        speedMps: 50,
        now: now,
      );
      expect(p.lat, a.lat);
      expect(p.lng, a.lng);
    });

    test('past total duration clamps at the dropoff', () {
      final p = currentPosFromTime(
        pickup: a,
        dropoff: b,
        dispatchedAt: now.subtract(const Duration(hours: 1)),
        speedMps: 50,
        now: now,
      );
      expect(p.lat, b.lat);
      expect(p.lng, b.lng);
    });

    test('halfway in time -> halfway in space at constant speed', () {
      final total = distanceMeters(a, b);
      final halfTime = total / 2 / 50; // seconds
      final p = currentPosFromTime(
        pickup: a,
        dropoff: b,
        dispatchedAt: now.subtract(Duration(milliseconds: (halfTime * 1000).round())),
        speedMps: 50,
        now: now,
      );
      expect(p.lat, closeTo((a.lat + b.lat) / 2, 1e-5));
    });
  });

  group('etaSeconds', () {
    final now = DateTime(2030, 1, 1, 12, 0, 0);
    test('non-negative; full duration when just dispatched', () {
      final total = distanceMeters(a, b);
      final eta = etaSeconds(
        pickup: a,
        dropoff: b,
        dispatchedAt: now,
        speedMps: 50,
        now: now,
      );
      expect(eta, (total / 50).round());
    });

    test('clamps to 0 once arrival time has passed', () {
      final eta = etaSeconds(
        pickup: a,
        dropoff: b,
        dispatchedAt: now.subtract(const Duration(hours: 1)),
        speedMps: 50,
        now: now,
      );
      expect(eta, 0);
    });
  });
}

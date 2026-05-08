import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/geo_pt.dart';

void main() {
  group('GeoPt invariants', () {
    test('valid Karachi point ok', () {
      const g = GeoPt(24.86, 67.0);
      expect(g.lat, 24.86);
      expect(g.lng, 67.0);
    });

    test('out-of-range lat fails the constructor assert', () {
      expect(() => GeoPt(91, 67), throwsAssertionError);
      expect(() => GeoPt(-91, 67), throwsAssertionError);
    });

    test('out-of-range lng fails the constructor assert', () {
      expect(() => GeoPt(24, 181), throwsAssertionError);
      expect(() => GeoPt(24, -181), throwsAssertionError);
    });

    test('fromMap rejects missing fields', () {
      expect(() => GeoPt.fromMap(const {}), throwsArgumentError);
      expect(() => GeoPt.fromMap(const {'lat': 0}), throwsArgumentError);
    });

    test('fromMap rejects out-of-range', () {
      expect(
        () => GeoPt.fromMap(const {'lat': 91, 'lng': 0}),
        throwsArgumentError,
      );
    });

    test('value equality + hashCode work', () {
      const a = GeoPt(24.0, 67.0);
      const b = GeoPt(24.0, 67.0);
      const c = GeoPt(24.0, 68.0);
      expect(a == b, isTrue);
      expect(a.hashCode, b.hashCode);
      expect(a == c, isFalse);
    });
  });
}

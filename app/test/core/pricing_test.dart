import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/core/pricing.dart';
import 'package:food_app/models/order_item.dart';

void main() {
  group('breakdown(items)', () {
    test('empty cart -> all zeros (PricingBreakdown.empty)', () {
      final b = breakdown(const []);
      expect(b.subtotal, 0);
      expect(b.deliveryFee, 0);
      expect(b.serviceFee, 0);
      expect(b.total, 0);
    });

    test('single item: subtotal + 50 delivery + 5% service', () {
      final b = breakdown(const [
        OrderItem(dishId: 'd1', name: 'A', qty: 2, unitPrice: 100),
      ]);
      expect(b.subtotal, 200);
      expect(b.deliveryFee, 50);
      // round(200 * 0.05) = 10
      expect(b.serviceFee, 10);
      expect(b.total, 200 + 50 + 10);
    });

    test('multiple items aggregate correctly', () {
      final b = breakdown(const [
        OrderItem(dishId: 'd1', name: 'A', qty: 1, unitPrice: 850),
        OrderItem(dishId: 'd2', name: 'B', qty: 2, unitPrice: 450),
      ]);
      expect(b.subtotal, 850 + 900);
      // round(1750 * 0.05) = 88
      expect(b.serviceFee, 88);
      expect(b.total, 1750 + 50 + 88);
    });

    test('PricingBreakdown rejects negative components', () {
      expect(
        () => PricingBreakdown(
          subtotal: -1,
          deliveryFee: 0,
          serviceFee: 0,
          total: 0,
        ),
        throwsAssertionError,
      );
    });
  });
}

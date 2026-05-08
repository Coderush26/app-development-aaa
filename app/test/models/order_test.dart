import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/order.dart';

void main() {
  group('OrderStatus parsing + extensions', () {
    test('parseOrderStatus maps wire strings correctly', () {
      expect(parseOrderStatus('pending'), OrderStatus.pending);
      expect(parseOrderStatus('confirmed'), OrderStatus.confirmed);
      expect(parseOrderStatus('preparing'), OrderStatus.preparing);
      expect(parseOrderStatus('ready'), OrderStatus.ready);
      expect(parseOrderStatus('out_for_delivery'), OrderStatus.outForDelivery);
      expect(parseOrderStatus('delivered'), OrderStatus.delivered);
      expect(parseOrderStatus('cancelled'), OrderStatus.cancelled);
      expect(parseOrderStatus('garbage'), OrderStatus.pending);
      expect(parseOrderStatus(null), OrderStatus.pending);
    });

    test('wireName round-trips parseOrderStatus', () {
      for (final s in OrderStatus.values) {
        expect(parseOrderStatus(s.wireName), s);
      }
    });

    test('isTerminal flags only delivered + cancelled', () {
      expect(OrderStatus.delivered.isTerminal, isTrue);
      expect(OrderStatus.cancelled.isTerminal, isTrue);
      expect(OrderStatus.pending.isTerminal, isFalse);
      expect(OrderStatus.outForDelivery.isTerminal, isFalse);
    });

    test('canBeAdvancedByOwner matches the spec flow', () {
      expect(OrderStatus.pending.canBeAdvancedByOwner, isTrue);
      expect(OrderStatus.confirmed.canBeAdvancedByOwner, isTrue);
      expect(OrderStatus.preparing.canBeAdvancedByOwner, isTrue);
      expect(OrderStatus.ready.canBeAdvancedByOwner, isTrue);
      expect(OrderStatus.outForDelivery.canBeAdvancedByOwner, isFalse);
      expect(OrderStatus.delivered.canBeAdvancedByOwner, isFalse);
      expect(OrderStatus.cancelled.canBeAdvancedByOwner, isFalse);
    });

    test('cancellation rules per actor', () {
      // Owner: any pre-OFD state
      expect(OrderStatus.pending.canBeCancelledByOwner, isTrue);
      expect(OrderStatus.ready.canBeCancelledByOwner, isTrue);
      expect(OrderStatus.outForDelivery.canBeCancelledByOwner, isFalse);
      expect(OrderStatus.delivered.canBeCancelledByOwner, isFalse);

      // Customer: pending only
      expect(OrderStatus.pending.canBeCancelledByCustomer, isTrue);
      expect(OrderStatus.confirmed.canBeCancelledByCustomer, isFalse);
    });
  });

  group('FoodOrder.fromMap', () {
    test('parses items, fees, statuses, geo', () {
      final order = FoodOrder.fromMap(
        id: 'o1',
        data: const {
          'customerId': 'cust',
          'customerName': 'Ali',
          'restaurantId': 'demo-rest',
          'restaurantName': 'Demo',
          'items': [
            {'dishId': 'd1', 'name': 'X', 'qty': 2, 'unitPrice': 200},
            {'dishId': 'd2', 'name': 'Y', 'qty': 1, 'unitPrice': 450},
          ],
          'subtotal': 850,
          'deliveryFee': 50,
          'serviceFee': 43,
          'total': 943,
          'status': 'preparing',
          'pickup': {'lat': 24.86, 'lng': 67.0},
          'dropoff': {'lat': 24.87, 'lng': 67.02},
          'simSpeedMps': 50,
        },
      );
      expect(order.id, 'o1');
      expect(order.customerName, 'Ali');
      expect(order.items, hasLength(2));
      expect(order.items.first.qty, 2);
      expect(order.subtotal, 850);
      expect(order.total, 943);
      expect(order.status, OrderStatus.preparing);
      expect(order.pickup.lat, 24.86);
      expect(order.dropoff.lng, 67.02);
      expect(order.courierPos, isNull);
      expect(order.dispatchedAt, isNull);
    });
  });
}

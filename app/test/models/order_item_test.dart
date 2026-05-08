import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/order_item.dart';

void main() {
  group('OrderItem invariants', () {
    test('valid construction is fine', () {
      const i = OrderItem(dishId: 'd1', name: 'X', qty: 2, unitPrice: 100);
      expect(i.qty, 2);
      expect(i.lineTotal, 200);
    });

    test('qty <= 0 fails the constructor assert', () {
      expect(
        () => OrderItem(dishId: 'd1', name: 'X', qty: 0, unitPrice: 100),
        throwsAssertionError,
      );
      expect(
        () => OrderItem(dishId: 'd1', name: 'X', qty: -3, unitPrice: 100),
        throwsAssertionError,
      );
    });

    test('negative unitPrice fails the constructor assert', () {
      expect(
        () => OrderItem(dishId: 'd1', name: 'X', qty: 1, unitPrice: -1),
        throwsAssertionError,
      );
    });

    test('empty dishId fails the constructor assert', () {
      expect(
        () => OrderItem(dishId: '', name: 'X', qty: 1, unitPrice: 1),
        throwsAssertionError,
      );
    });

    test('fromMap rejects qty <= 0', () {
      expect(
        () => OrderItem.fromMap(const {
          'dishId': 'd1',
          'name': 'X',
          'qty': 0,
          'unitPrice': 1,
        }),
        throwsArgumentError,
      );
    });

    test('fromMap rejects missing dishId', () {
      expect(
        () => OrderItem.fromMap(const {
          'name': 'X',
          'qty': 1,
          'unitPrice': 1,
        }),
        throwsArgumentError,
      );
    });
  });
}

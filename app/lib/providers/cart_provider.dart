import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart.dart';
import '../models/dish.dart';
import '../models/order_item.dart';
import '../services/order_service.dart';

class CartNotifier extends Notifier<Cart> {
  @override
  Cart build() => Cart.empty();

  bool isFromDifferentRestaurant(Dish dish) =>
      state.isNotEmpty && state.restaurantId != dish.restaurantId;

  /// Append `dish` to the cart. Increments existing line if already present.
  /// Caller MUST first check `isFromDifferentRestaurant`; this method does not.
  void addItem(Dish dish, {required String restaurantName}) {
    final items = List<OrderItem>.of(state.items);
    final existing = items.indexWhere((i) => i.dishId == dish.id);
    if (existing >= 0) {
      items[existing] = items[existing].copyWith(qty: items[existing].qty + 1);
    } else {
      items.add(OrderItem(
        dishId: dish.id,
        name: dish.name,
        qty: 1,
        unitPrice: dish.price,
      ));
    }
    state = Cart(
      restaurantId: dish.restaurantId,
      restaurantName: restaurantName,
      items: items,
    );
  }

  /// Wipes existing cart and starts fresh with this dish (for the
  /// "switch restaurant" confirm flow).
  void replaceWithItem(Dish dish, {required String restaurantName}) {
    state = Cart(
      restaurantId: dish.restaurantId,
      restaurantName: restaurantName,
      items: [
        OrderItem(
          dishId: dish.id,
          name: dish.name,
          qty: 1,
          unitPrice: dish.price,
        ),
      ],
    );
  }

  void increment(String dishId) {
    final items = List<OrderItem>.of(state.items);
    final i = items.indexWhere((it) => it.dishId == dishId);
    if (i < 0) return;
    items[i] = items[i].copyWith(qty: items[i].qty + 1);
    state = state.copyWith(items: items);
  }

  void decrement(String dishId) {
    final items = List<OrderItem>.of(state.items);
    final i = items.indexWhere((it) => it.dishId == dishId);
    if (i < 0) return;
    if (items[i].qty <= 1) {
      items.removeAt(i);
    } else {
      items[i] = items[i].copyWith(qty: items[i].qty - 1);
    }
    state = items.isEmpty ? Cart.empty() : state.copyWith(items: items);
  }

  void remove(String dishId) {
    final items = List<OrderItem>.of(state.items)
      ..removeWhere((i) => i.dishId == dishId);
    state = items.isEmpty ? Cart.empty() : state.copyWith(items: items);
  }

  void clear() => state = Cart.empty();
}

final cartProvider =
    NotifierProvider<CartNotifier, Cart>(CartNotifier.new);

// ---------------------------------------------------------------------------
// OrderService DI
// ---------------------------------------------------------------------------
final firebaseFunctionsProvider = Provider<FirebaseFunctions>(
  (_) => FirebaseFunctions.instanceFor(region: 'asia-south1'),
);

final orderServiceProvider = Provider<OrderService>(
  (ref) => OrderService(
    ref.watch(firebaseFunctionsProvider),
    FirebaseFirestore.instance,
  ),
);

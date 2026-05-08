import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/cart.dart';
import '../models/dish.dart';
import '../models/order_item.dart';
import '../services/cart_storage.dart';
import '../services/order_service.dart';
import 'firebase_provider.dart';

final cartStorageProvider = Provider<CartStorage>(
  (ref) => CartStorage(ref.watch(sharedPreferencesProvider)),
);

class CartNotifier extends Notifier<Cart> {
  late CartStorage _storage;

  @override
  Cart build() {
    _storage = ref.read(cartStorageProvider);
    // Save on every state change. listenSelf fires after build returns so
    // the initial load from disk is not redundantly written back.
    listenSelf((prev, next) {
      // Fire-and-forget; SharedPreferences is fast.
      _storage.save(next);
    });
    return _storage.load();
  }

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
    // When the cart empties, drop the restaurant identity too.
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
// OrderService DI (firebaseFunctionsProvider lives in firebase_provider.dart)
// ---------------------------------------------------------------------------
final orderServiceProvider = Provider<OrderService>(
  (ref) => OrderService(
    ref.watch(firebaseFunctionsProvider),
    FirebaseFirestore.instance,
  ),
);

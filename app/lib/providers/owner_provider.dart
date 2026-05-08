import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dish.dart';
import '../models/order.dart';
import 'auth_provider.dart';

/// Active incoming orders for the signed-in owner.
/// Sorted newest first; cancelled / delivered are excluded so the spec's
/// "removes within 5 seconds of cancellation" check passes naturally.
final ownerActiveOrdersProvider =
    StreamProvider.autoDispose<List<FoodOrder>>((ref) {
  final user = ref.watch(appUserProvider).asData?.value;
  if (user == null || !user.isOwner || user.restaurantId == null) {
    return Stream.value(const []);
  }
  final activeWire =
      OrderStatusX.ownerActive.map((s) => s.wireName).toList(growable: false);
  return FirebaseFirestore.instance
      .collection('orders')
      .where('restaurantId', isEqualTo: user.restaurantId)
      .where('status', whereIn: activeWire)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(FoodOrder.fromDoc).toList(growable: false));
});

/// Owner's recently completed orders (delivered / cancelled). Optional view.
final ownerHistoryOrdersProvider =
    StreamProvider.autoDispose<List<FoodOrder>>((ref) {
  final user = ref.watch(appUserProvider).asData?.value;
  if (user == null || !user.isOwner || user.restaurantId == null) {
    return Stream.value(const []);
  }
  return FirebaseFirestore.instance
      .collection('orders')
      .where('restaurantId', isEqualTo: user.restaurantId)
      .where('status', whereIn: ['delivered', 'cancelled'])
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots()
      .map((s) => s.docs.map(FoodOrder.fromDoc).toList(growable: false));
});

/// Dishes belonging to the signed-in owner's restaurant.
final ownerDishesProvider =
    StreamProvider.autoDispose<List<Dish>>((ref) {
  final user = ref.watch(appUserProvider).asData?.value;
  if (user == null || !user.isOwner || user.restaurantId == null) {
    return Stream.value(const []);
  }
  return FirebaseFirestore.instance
      .collection('restaurants/${user.restaurantId}/dishes')
      .snapshots()
      .map((s) => s.docs.map(Dish.fromDoc).toList(growable: false));
});

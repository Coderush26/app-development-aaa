import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/order.dart';
import 'auth_provider.dart';

/// Live single-order stream by id. Returns null if the doc does not exist
/// (or the rules deny read).
final orderProvider = StreamProvider.autoDispose
    .family<FoodOrder?, String>((ref, orderId) {
  if (orderId.isEmpty) return Stream.value(null);
  return FirebaseFirestore.instance
      .doc('orders/$orderId')
      .snapshots()
      .map((d) => d.exists ? FoodOrder.fromDoc(d) : null);
});

/// All non-terminal orders for the signed-in customer. Used for the
/// "active order" banner and an Orders tab.
final customerActiveOrdersProvider =
    StreamProvider.autoDispose<List<FoodOrder>>((ref) {
  final user = ref.watch(appUserProvider).asData?.value;
  if (user == null || !user.isCustomer) {
    return Stream.value(const []);
  }
  const activeWire = [
    'pending',
    'confirmed',
    'preparing',
    'ready',
    'out_for_delivery',
  ];
  return FirebaseFirestore.instance
      .collection('orders')
      .where('customerId', isEqualTo: user.uid)
      .where('status', whereIn: activeWire)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(FoodOrder.fromDoc).toList(growable: false));
});

/// EVERY order this customer has placed, newest first. Drives the order
/// history tab.
final customerAllOrdersProvider =
    StreamProvider.autoDispose<List<FoodOrder>>((ref) {
  final user = ref.watch(appUserProvider).asData?.value;
  if (user == null || !user.isCustomer) {
    return Stream.value(const []);
  }
  return FirebaseFirestore.instance
      .collection('orders')
      .where('customerId', isEqualTo: user.uid)
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map(FoodOrder.fromDoc).toList(growable: false));
});

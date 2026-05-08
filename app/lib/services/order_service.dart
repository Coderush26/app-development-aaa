import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../core/pricing.dart';
import '../models/geo_pt.dart';
import '../models/order_item.dart';

/// All client-side order writes. Each method maps onto a transition that
/// firestore.rules permits. If a write is rejected the underlying exception
/// surfaces to the UI as a snackbar.
class OrderService {
  OrderService(this._db, this._auth);
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  String get _uid {
    final u = _auth.currentUser;
    if (u == null) {
      throw StateError('Not signed in.');
    }
    return u.uid;
  }

  // -------- CREATE (customer) --------
  Future<String> placeOrder({
    required String restaurantId,
    required String restaurantName,
    required GeoPt pickup,
    required GeoPt dropoff,
    required List<OrderItem> items,
    required String customerName,
  }) async {
    if (items.isEmpty) {
      throw ArgumentError('Cart is empty.');
    }
    final br = breakdown(items);
    final ref = _db.collection('orders').doc();
    await ref.set({
      'customerId': _uid,
      'customerName': customerName,
      'restaurantId': restaurantId,
      'restaurantName': restaurantName,
      'items': items.map((i) => i.toMap()).toList(),
      'subtotal': br.subtotal,
      'deliveryFee': br.deliveryFee,
      'serviceFee': br.serviceFee,
      'total': br.total,
      'status': 'pending',
      'pickup': pickup.toMap(),
      'dropoff': dropoff.toMap(),
      'courierPos': null,
      'courierName': null,
      'courierVehicle': null,
      'simSpeedMps': K.simSpeedMps,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'dispatchedAt': null,
    });
    return ref.id;
  }

  // -------- ADVANCE (owner) --------
  static const _flow = [
    'pending',
    'confirmed',
    'preparing',
    'ready',
    'out_for_delivery',
  ];

  /// Owner taps "Advance". Rules verify the actor + transition + field set.
  Future<String> advanceOrder(String orderId) async {
    final ref = _db.doc('orders/$orderId');
    return await _db.runTransaction<String>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) throw StateError('Order not found.');
      final cur = snap.data()!;
      final i = _flow.indexOf(cur['status'] as String);
      if (i < 0 || i >= _flow.length - 1) {
        throw StateError('Cannot advance from ${cur['status']}.');
      }
      final next = _flow[i + 1];
      final patch = <String, Object?>{
        'status': next,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (next == 'out_for_delivery') {
        // Pick a random courier from the seeded fleet.
        final couriers = await _db.collection('couriers').limit(20).get();
        if (couriers.docs.isEmpty) {
          throw StateError('No couriers seeded.');
        }
        final c = (couriers.docs..shuffle()).first.data();
        patch['dispatchedAt'] = FieldValue.serverTimestamp();
        patch['courierPos'] = (cur['pickup'] as Map);
        patch['courierName'] = c['name'];
        patch['courierVehicle'] = c['vehicle'];
        patch['simSpeedMps'] = K.simSpeedMps;
      }
      tx.update(ref, patch);
      return next;
    });
  }

  // -------- CANCEL --------
  /// Cancel by either party. Rules enforce: customer only-while-pending;
  /// owner only pre-out_for_delivery.
  Future<void> cancelOrder(String orderId, {required bool byOwner}) async {
    await _db.doc('orders/$orderId').update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
      'cancelledBy': byOwner ? 'owner' : 'customer',
    });
  }

  // -------- DELIVERED (client-triggered) --------
  /// Called by either viewer when the deterministic timer says the courier
  /// has arrived. Rules enforce status was OFD and only changed allowed fields.
  Future<void> markDelivered(String orderId, {required GeoPt finalPos}) async {
    await _db.doc('orders/$orderId').update({
      'status': 'delivered',
      'updatedAt': FieldValue.serverTimestamp(),
      'deliveredAt': FieldValue.serverTimestamp(),
      'courierPos': finalPos.toMap(),
    });
  }
}

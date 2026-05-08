import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/geo_pt.dart';
import '../models/order_item.dart';

/// Client wrapper around our Cloud Functions. Each method maps onto one
/// callable; the function enforces the role / state-machine / fee rules
/// server-side so the client doesn't have to.
class OrderService {
  OrderService(this._fns, this._db);
  final FirebaseFunctions _fns;
  final FirebaseFirestore _db;

  /// CREATE -- customer-only.
  /// Returns the new order id. The server recomputes totals from the
  /// dish prices on its own; what we send is a hint, not the source of truth.
  Future<String> placeOrder({
    required String restaurantId,
    required GeoPt dropoff,
    required List<OrderItem> items,
  }) async {
    final res = await _fns.httpsCallable('placeOrder').call(<String, Object?>{
      'restaurantId': restaurantId,
      'dropoff': dropoff.toMap(),
      'items': items
          .map((i) => <String, Object?>{'dishId': i.dishId, 'qty': i.qty})
          .toList(),
    });
    final data = Map<String, Object?>.from(res.data as Map);
    return data['orderId'] as String;
  }

  /// ADVANCE -- owner-only.
  /// Server validates: requestor is owner of the order's restaurant + the
  /// transition is sequential. Returns the new status.
  Future<String> advanceOrder(String orderId) async {
    final res = await _fns.httpsCallable('advanceOrder').call(<String, Object?>{
      'orderId': orderId,
    });
    return (res.data as Map)['status'] as String;
  }

  /// CANCEL -- customer (only while pending) OR owner (only pre-OFD).
  Future<void> cancelOrder(String orderId) async {
    await _fns.httpsCallable('cancelOrder').call(<String, Object?>{
      'orderId': orderId,
    });
  }

  /// One-shot stream of an order doc (used by the order detail screen).
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchOrder(String orderId) =>
      _db.doc('orders/$orderId').snapshots();
}

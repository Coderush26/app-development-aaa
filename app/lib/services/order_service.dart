import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../models/geo_pt.dart';
import '../models/order_item.dart';

/// Surfaces a Cloud Functions error to the UI with a stable code + message.
/// `e.code` reflects the firebase-functions code (`unauthenticated`,
/// `permission-denied`, `failed-precondition`, `not-found`, etc.) so the
/// snackbar can show something meaningful.
class OrderServiceException implements Exception {
  final String code;
  final String message;
  final dynamic details;
  OrderServiceException({
    required this.code,
    required this.message,
    this.details,
  });

  @override
  String toString() => '[$code] $message';
}

T _wrap<T>(Object e) {
  if (e is FirebaseFunctionsException) {
    debugPrint(
        'Cloud Functions error: code=${e.code} message="${e.message}" details=${e.details}');
    throw OrderServiceException(
      code: e.code,
      message: e.message ?? 'Unknown error',
      details: e.details,
    );
  }
  throw e;
}

/// Client wrapper around our Cloud Functions. Each method maps onto one
/// callable; the function enforces the role / state-machine / fee rules
/// server-side so the client doesn't have to.
class OrderService {
  OrderService(this._fns, this._db);
  final FirebaseFunctions _fns;
  final FirebaseFirestore _db;

  /// CREATE -- customer-only.
  Future<String> placeOrder({
    required String restaurantId,
    required GeoPt dropoff,
    required List<OrderItem> items,
  }) async {
    try {
      final res = await _fns.httpsCallable('placeOrder').call<Object?>(<String, Object?>{
        'restaurantId': restaurantId,
        'dropoff': dropoff.toMap(),
        'items': items
            .map((i) => <String, Object?>{'dishId': i.dishId, 'qty': i.qty})
            .toList(),
      });
      final data = Map<String, Object?>.from(res.data as Map);
      return data['orderId'] as String;
    } catch (e) {
      _wrap<String>(e);
      rethrow; // unreachable — _wrap always throws
    }
  }

  /// ADVANCE -- owner-only.
  Future<String> advanceOrder(String orderId) async {
    try {
      final res = await _fns.httpsCallable('advanceOrder').call<Object?>(<String, Object?>{
        'orderId': orderId,
      });
      return (res.data as Map)['status'] as String;
    } catch (e) {
      _wrap<String>(e);
      rethrow;
    }
  }

  /// CANCEL -- customer (only while pending) OR owner (only pre-OFD).
  Future<void> cancelOrder(String orderId) async {
    try {
      await _fns.httpsCallable('cancelOrder').call<Object?>(<String, Object?>{
        'orderId': orderId,
      });
    } catch (e) {
      _wrap<void>(e);
    }
  }

  /// One-shot stream of an order doc (used by the order detail screen).
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchOrder(String orderId) =>
      _db.doc('orders/$orderId').snapshots();
}

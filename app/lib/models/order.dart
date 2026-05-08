import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'geo_pt.dart';
import 'order_item.dart';

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  outForDelivery,
  delivered,
  cancelled,
}

/// I12 fix: log unknown wire values so a server-side typo or version drift
/// is debuggable rather than silently classified as "pending".
OrderStatus parseOrderStatus(String? raw) {
  switch (raw) {
    case 'pending':
      return OrderStatus.pending;
    case 'confirmed':
      return OrderStatus.confirmed;
    case 'preparing':
      return OrderStatus.preparing;
    case 'ready':
      return OrderStatus.ready;
    case 'out_for_delivery':
      return OrderStatus.outForDelivery;
    case 'delivered':
      return OrderStatus.delivered;
    case 'cancelled':
      return OrderStatus.cancelled;
    default:
      assert(() {
        debugPrint('parseOrderStatus: unknown status "$raw" -> defaulting to pending');
        return true;
      }());
      return OrderStatus.pending;
  }
}

extension OrderStatusX on OrderStatus {
  /// String written to Firestore; matches the values enumerated in
  /// firestore.rules and the FLOW constant in advanceOrder.ts.
  String get wireName {
    switch (this) {
      case OrderStatus.pending:
        return 'pending';
      case OrderStatus.confirmed:
        return 'confirmed';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.ready:
        return 'ready';
      case OrderStatus.outForDelivery:
        return 'out_for_delivery';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  String get label {
    switch (this) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.confirmed:
        return 'Confirmed';
      case OrderStatus.preparing:
        return 'Preparing';
      case OrderStatus.ready:
        return 'Ready for pickup';
      case OrderStatus.outForDelivery:
        return 'Out for delivery';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }

  /// Owner action label that ADVANCES this status one step.
  /// Returns null for terminal states.
  String? get advanceLabel {
    switch (this) {
      case OrderStatus.pending:
        return 'Confirm order';
      case OrderStatus.confirmed:
        return 'Start preparing';
      case OrderStatus.preparing:
        return 'Mark ready';
      case OrderStatus.ready:
        return 'Out for delivery';
      case OrderStatus.outForDelivery:
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        return null;
    }
  }

  bool get isTerminal =>
      this == OrderStatus.delivered || this == OrderStatus.cancelled;

  bool get canBeAdvancedByOwner => advanceLabel != null;
  bool get canBeCancelledByOwner =>
      this == OrderStatus.pending ||
      this == OrderStatus.confirmed ||
      this == OrderStatus.preparing ||
      this == OrderStatus.ready;
  bool get canBeCancelledByCustomer => this == OrderStatus.pending;

  /// Active statuses an owner sees in the incoming queue.
  static List<OrderStatus> get ownerActive => const [
        OrderStatus.pending,
        OrderStatus.confirmed,
        OrderStatus.preparing,
        OrderStatus.ready,
        OrderStatus.outForDelivery,
      ];

  /// Steps shown in the customer's progress indicator.
  static List<OrderStatus> get progressSteps => const [
        OrderStatus.pending,
        OrderStatus.confirmed,
        OrderStatus.preparing,
        OrderStatus.ready,
        OrderStatus.outForDelivery,
        OrderStatus.delivered,
      ];
}

class FoodOrder {
  final String id;
  final String customerId;
  final String customerName;
  final String restaurantId;
  final String? restaurantName;
  final List<OrderItem> items;
  final double subtotal;
  final double deliveryFee;
  final double serviceFee;
  final double total;
  final OrderStatus status;
  final GeoPt pickup;
  final GeoPt dropoff;
  final GeoPt? courierPos;
  final String? courierName;
  final String? courierVehicle;
  final double simSpeedMps;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? dispatchedAt;
  final DateTime? deliveredAt;
  final String? cancelledBy;

  const FoodOrder({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.restaurantId,
    required this.restaurantName,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.serviceFee,
    required this.total,
    required this.status,
    required this.pickup,
    required this.dropoff,
    required this.courierPos,
    required this.courierName,
    required this.courierVehicle,
    required this.simSpeedMps,
    required this.createdAt,
    required this.updatedAt,
    required this.dispatchedAt,
    required this.deliveredAt,
    required this.cancelledBy,
  });

  static DateTime? _ts(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return null;
  }

  factory FoodOrder.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return FoodOrder(
      id: id,
      customerId: data['customerId'] as String? ?? '',
      customerName: data['customerName'] as String? ?? 'Customer',
      restaurantId: data['restaurantId'] as String? ?? '',
      restaurantName: data['restaurantName'] as String?,
      items: ((data['items'] as List?) ?? const [])
          .whereType<Map>()
          .map((m) => OrderItem.fromMap(Map<String, dynamic>.from(m)))
          .toList(growable: false),
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0,
      deliveryFee: (data['deliveryFee'] as num?)?.toDouble() ?? 0,
      serviceFee: (data['serviceFee'] as num?)?.toDouble() ?? 0,
      total: (data['total'] as num?)?.toDouble() ?? 0,
      status: parseOrderStatus(data['status'] as String?),
      pickup: GeoPt.fromAny(data['pickup']),
      dropoff: GeoPt.fromAny(data['dropoff']),
      courierPos:
          data['courierPos'] == null ? null : GeoPt.fromAny(data['courierPos']),
      courierName: data['courierName'] as String?,
      courierVehicle: data['courierVehicle'] as String?,
      simSpeedMps: (data['simSpeedMps'] as num?)?.toDouble() ?? 50,
      createdAt: _ts(data['createdAt']),
      updatedAt: _ts(data['updatedAt']),
      dispatchedAt: _ts(data['dispatchedAt']),
      deliveredAt: _ts(data['deliveredAt']),
      cancelledBy: data['cancelledBy'] as String?,
    );
  }

  factory FoodOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    return FoodOrder.fromMap(
      id: doc.id,
      data: doc.data() ?? const <String, dynamic>{},
    );
  }
}

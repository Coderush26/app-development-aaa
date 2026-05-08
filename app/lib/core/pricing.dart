import 'constants.dart';
import '../models/order_item.dart';

class PricingBreakdown {
  final double subtotal;
  final double deliveryFee;
  final double serviceFee;
  final double total;

  const PricingBreakdown({
    required this.subtotal,
    required this.deliveryFee,
    required this.serviceFee,
    required this.total,
  })  : assert(subtotal >= 0, 'subtotal must be non-negative'),
        assert(deliveryFee >= 0, 'deliveryFee must be non-negative'),
        assert(serviceFee >= 0, 'serviceFee must be non-negative'),
        assert(total >= 0, 'total must be non-negative');

  static const empty = PricingBreakdown(
    subtotal: 0,
    deliveryFee: 0,
    serviceFee: 0,
    total: 0,
  );
}

/// Single source of truth for fee math. Mirror of server-side placeOrder.
PricingBreakdown breakdown(List<OrderItem> items) {
  if (items.isEmpty) return PricingBreakdown.empty;
  final subtotal = items.fold<double>(0, (s, i) => s + i.qty * i.unitPrice);
  final svc = (subtotal * K.servicePct).roundToDouble();
  return PricingBreakdown(
    subtotal: subtotal,
    deliveryFee: K.deliveryFee,
    serviceFee: svc,
    total: subtotal + K.deliveryFee + svc,
  );
}

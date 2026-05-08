import '../core/pricing.dart';
import 'order_item.dart';

/// Customer-side cart. Lives only in client state; the server has no
/// concept of "the cart" -- it sees an order at checkout time.
class Cart {
  final String? restaurantId;
  final String? restaurantName;
  final List<OrderItem> items;

  const Cart({
    this.restaurantId,
    this.restaurantName,
    this.items = const [],
  });

  factory Cart.empty() => const Cart();

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;
  int get totalQty => items.fold<int>(0, (s, i) => s + i.qty);

  PricingBreakdown get pricing => breakdown(items);

  Cart copyWith({
    String? restaurantId,
    String? restaurantName,
    List<OrderItem>? items,
  }) =>
      Cart(
        restaurantId: restaurantId ?? this.restaurantId,
        restaurantName: restaurantName ?? this.restaurantName,
        items: items ?? this.items,
      );
}

import '../core/pricing.dart';
import 'order_item.dart';

/// Customer-side cart. Lives only in client state; the server has no
/// concept of "the cart" -- it sees an order at checkout time.
///
/// Invariants (enforced by [CartNotifier], not by the type itself):
///   - if [items] is empty, [restaurantId] / [restaurantName] must be null
///   - all items belong to [restaurantId]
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

  /// Only [items] is patchable. Restaurant identity is set by the constructor;
  /// to swap restaurant, build a new [Cart] explicitly. (This avoids the
  /// pitfall where copyWith(items: []) would leave restaurantId stale.)
  Cart copyWith({List<OrderItem>? items}) => Cart(
        restaurantId: restaurantId,
        restaurantName: restaurantName,
        items: items ?? this.items,
      );

  @override
  bool operator ==(Object other) =>
      other is Cart &&
      other.restaurantId == restaurantId &&
      other.restaurantName == restaurantName &&
      _listEq(other.items, items);

  @override
  int get hashCode =>
      Object.hash(restaurantId, restaurantName, Object.hashAll(items));

  static bool _listEq<T>(List<T> a, List<T> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

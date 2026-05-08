/// Item line on a cart and on a placed order. Server recomputes prices, so
/// `unitPrice` here is the value last seen by the client; the canonical price
/// lives on the dish doc and is re-read by the placeOrder Cloud Function.
class OrderItem {
  final String dishId;
  final String name;
  final int qty;
  final double unitPrice;

  const OrderItem({
    required this.dishId,
    required this.name,
    required this.qty,
    required this.unitPrice,
  })  : assert(dishId.length > 0, 'dishId required'),
        assert(qty > 0, 'qty must be positive'),
        assert(unitPrice >= 0, 'unitPrice must be non-negative');

  double get lineTotal => qty * unitPrice;

  OrderItem copyWith({int? qty}) => OrderItem(
        dishId: dishId,
        name: name,
        qty: qty ?? this.qty,
        unitPrice: unitPrice,
      );

  Map<String, dynamic> toMap() => {
        'dishId': dishId,
        'name': name,
        'qty': qty,
        'unitPrice': unitPrice,
      };

  factory OrderItem.fromMap(Map<String, dynamic> m) {
    final dishId = m['dishId'] as String? ?? '';
    if (dishId.isEmpty) {
      throw ArgumentError('OrderItem requires dishId, got: $m');
    }
    final qty = (m['qty'] as num?)?.toInt() ?? 0;
    if (qty <= 0) {
      throw ArgumentError('OrderItem qty must be positive, got: $qty');
    }
    final unitPrice = (m['unitPrice'] as num?)?.toDouble() ?? 0;
    if (unitPrice < 0 || !unitPrice.isFinite) {
      throw ArgumentError('OrderItem unitPrice invalid: $unitPrice');
    }
    return OrderItem(
      dishId: dishId,
      name: m['name'] as String? ?? '',
      qty: qty,
      unitPrice: unitPrice,
    );
  }
}

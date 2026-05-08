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
  });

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

  factory OrderItem.fromMap(Map<String, dynamic> m) => OrderItem(
        dishId: m['dishId'] as String,
        name: m['name'] as String? ?? '',
        qty: (m['qty'] as num).toInt(),
        unitPrice: (m['unitPrice'] as num).toDouble(),
      );
}

import 'package:cloud_firestore/cloud_firestore.dart';

class Review {
  final String id;
  final String customerId;
  final String customerName;
  final int rating; // 1..5
  final String comment;
  final DateTime? createdAt;

  const Review({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    final raw = (m['rating'] as num?)?.toInt() ?? 0;
    return Review(
      id: doc.id,
      customerId: m['customerId'] as String? ?? '',
      customerName: m['customerName'] as String? ?? 'Customer',
      rating: raw.clamp(1, 5),
      comment: m['comment'] as String? ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

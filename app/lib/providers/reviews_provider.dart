import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/review.dart';

class RatingSummary {
  final double average;
  final int count;
  const RatingSummary({required this.average, required this.count});
  static const empty = RatingSummary(average: 0, count: 0);
}

/// Stream of recent reviews for a restaurant (newest first).
final restaurantReviewsProvider =
    StreamProvider.autoDispose.family<List<Review>, String>((ref, rid) {
  if (rid.isEmpty) return Stream.value(const []);
  return FirebaseFirestore.instance
      .collection('restaurants/$rid/reviews')
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots()
      .map((s) => s.docs.map(Review.fromDoc).toList(growable: false));
});

/// Average rating + count, derived from the same stream.
final restaurantRatingProvider =
    Provider.autoDispose.family<RatingSummary, String>((ref, rid) {
  final list = ref.watch(restaurantReviewsProvider(rid)).asData?.value;
  if (list == null || list.isEmpty) return RatingSummary.empty;
  final total = list.fold<int>(0, (s, r) => s + r.rating);
  return RatingSummary(
    average: total / list.length,
    count: list.length,
  );
});

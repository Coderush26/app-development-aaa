import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dish.dart';
import '../models/restaurant.dart';

/// Real-time stream of every dish across every restaurant. Drives the
/// customer's vertical video feed. New dishes from the owner's "Add Dish"
/// flow show up here within ~1 second (Firestore listener).
///
/// I1 fix: orderBy by document id + cap at 50 dishes so the feed has a
/// stable, deterministic order. Without this, every `orderCount` increment
/// would reshuffle the PageView and bump the customer off whatever they
/// were watching.
final dishFeedProvider = StreamProvider.autoDispose<List<Dish>>((ref) {
  return FirebaseFirestore.instance
      .collectionGroup('dishes')
      .orderBy(FieldPath.documentId)
      .limit(50)
      .snapshots()
      .map((s) => s.docs
          .map((d) => Dish.fromDoc(
                d as DocumentSnapshot<Map<String, dynamic>>,
              ))
          .toList(growable: false));
});

/// Single restaurant by id, used for the dish detail screen + checkout.
final restaurantProvider =
    StreamProvider.autoDispose.family<Restaurant?, String>((ref, rid) {
  if (rid.isEmpty) return Stream.value(null);
  return FirebaseFirestore.instance
      .doc('restaurants/$rid')
      .snapshots()
      .map((d) => d.exists ? Restaurant.fromDoc(d) : null);
});

/// Single dish by (restaurantId, dishId). Used by detail / cart screens
/// that need to refresh against the latest server-side state.
final dishProvider =
    StreamProvider.autoDispose.family<Dish?, ({String rid, String did})>(
  (ref, key) {
    if (key.rid.isEmpty || key.did.isEmpty) return Stream.value(null);
    return FirebaseFirestore.instance
        .doc('restaurants/${key.rid}/dishes/${key.did}')
        .snapshots()
        .map((d) => d.exists ? Dish.fromDoc(d) : null);
  },
);

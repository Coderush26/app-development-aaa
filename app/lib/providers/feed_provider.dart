import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dish.dart';
import '../models/restaurant.dart';

/// How many dishes to fetch on the first feed load. Keeping this low gets
/// the customer onto the first video FAST. The provider grows this number
/// as the user scrolls deeper (see [feedPageSizeProvider]).
const int kFeedInitialPage = 8;

/// How many more dishes to load when the user nears the end of the feed.
const int kFeedPageStep = 8;

/// State holder for the current feed window size. The page-size grows
/// as the user scrolls, the Firestore listener re-issues with the new
/// limit, and Riverpod auto-disposes the previous subscription.
final feedPageSizeProvider = StateProvider.autoDispose<int>(
  (_) => kFeedInitialPage,
);

/// Real-time stream of dishes for the customer's vertical video feed.
///
/// I1 fix: orderBy by document id + limited window so the feed has a
/// stable, deterministic order. The window grows via [feedPageSizeProvider]
/// when the user scrolls past the last few items in the FeedPage.
///
/// New dishes from the owner's "Add Dish" flow show up here within
/// ~1 second (Firestore listener), as long as they fall inside the
/// current window.
final dishFeedProvider = StreamProvider.autoDispose<List<Dish>>((ref) {
  final pageSize = ref.watch(feedPageSizeProvider);
  return FirebaseFirestore.instance
      .collectionGroup('dishes')
      .orderBy(FieldPath.documentId)
      .limit(pageSize)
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

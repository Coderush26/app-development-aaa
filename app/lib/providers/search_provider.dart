import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dish.dart';
import '../services/nlp_service.dart';
import 'cart_provider.dart';

final nlpServiceProvider = Provider<NlpService>(
  (ref) => NlpService(ref.watch(firebaseFunctionsProvider)),
);

class SearchPayload {
  final NlpFilter filter;
  final List<Dish> dishes;
  const SearchPayload({required this.filter, required this.dishes});
}

/// Family keyed by query string. Auto-disposes when nothing watches it.
final searchProvider =
    FutureProvider.autoDispose.family<SearchPayload, String>(
  (ref, query) async {
    final svc = ref.watch(nlpServiceProvider);
    final result = await svc.search(query);
    if (result.results.isEmpty) {
      return SearchPayload(filter: result.filter, dishes: const []);
    }
    final db = FirebaseFirestore.instance;
    // Fan-out doc reads in parallel; small N (<= 30 results capped server-side).
    final snaps = await Future.wait(
      result.results.map((h) =>
          db.doc('restaurants/${h.restaurantId}/dishes/${h.id}').get()),
    );
    final dishes = snaps
        .where((s) => s.exists)
        .map((s) => Dish.fromDoc(s))
        .toList(growable: false);
    return SearchPayload(filter: result.filter, dishes: dishes);
  },
);

import 'package:cloud_functions/cloud_functions.dart';

class NlpFilter {
  final String? cuisine;
  final List<String> dietary;
  final num? priceMin;
  final num? priceMax;
  final bool? spicy;
  final bool? popular;
  final bool? nearMe;
  final String? freeText;

  const NlpFilter({
    this.cuisine,
    this.dietary = const [],
    this.priceMin,
    this.priceMax,
    this.spicy,
    this.popular,
    this.nearMe,
    this.freeText,
  });

  factory NlpFilter.fromMap(Map<String, dynamic> m) => NlpFilter(
        cuisine: m['cuisine'] as String?,
        dietary: ((m['dietary'] as List?) ?? const [])
            .whereType<String>()
            .toList(growable: false),
        priceMin: m['price_min'] as num?,
        priceMax: m['price_max'] as num?,
        spicy: m['spicy'] as bool?,
        popular: m['popular'] as bool?,
        nearMe: m['near_me'] as bool?,
        freeText: m['free_text'] as String?,
      );

  /// Human-readable summary for chips above the results list.
  List<String> get chipLabels {
    final out = <String>[];
    if (cuisine != null && cuisine!.isNotEmpty) out.add(cuisine!);
    out.addAll(dietary.map((d) => d.replaceAll('_', '-')));
    if (spicy == true) out.add('spicy');
    if (popular == true) out.add('popular');
    if (nearMe == true) out.add('near me');
    if (priceMax != null) out.add('< Rs $priceMax');
    if (priceMin != null) out.add('> Rs $priceMin');
    return out;
  }
}

class NlpHit {
  final String id;
  final String restaurantId;
  const NlpHit({required this.id, required this.restaurantId});
}

class NlpResult {
  final NlpFilter filter;
  final List<NlpHit> results;
  const NlpResult({required this.filter, required this.results});
}

class NlpService {
  NlpService(this._fns);
  final FirebaseFunctions _fns;

  Future<NlpResult> search(String query) async {
    final res =
        await _fns.httpsCallable('nlpSearch').call(<String, Object?>{
      'query': query,
    });
    final data = Map<String, dynamic>.from(res.data as Map);
    final filter = NlpFilter.fromMap(
      Map<String, dynamic>.from(data['filter'] as Map),
    );
    final results = ((data['results'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => NlpHit(
              id: m['id'] as String? ?? '',
              restaurantId: m['restaurantId'] as String? ?? '',
            ))
        .where((h) => h.id.isNotEmpty)
        .toList(growable: false);
    return NlpResult(filter: filter, results: results);
  }
}

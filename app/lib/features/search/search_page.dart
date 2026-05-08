import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/dish.dart';
import '../../providers/search_provider.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../dish/dish_detail_page.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});
  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _ctl = TextEditingController();
  String _query = '';

  static const _examples = [
    'Something spicy and vegetarian under 500',
    "What's popular near me right now",
    "I want sushi but I'm gluten-free",
  ];

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  void _runQuery(String q) {
    final trimmed = q.trim();
    if (trimmed == _query) return;
    setState(() => _query = trimmed);
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasQuery = _query.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _ctl,
          autofocus: true,
          textInputAction: TextInputAction.search,
          onSubmitted: _runQuery,
          decoration: InputDecoration(
            hintText: 'Try "spicy vegetarian under 500"',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
            hintStyle: TextStyle(color: scheme.onSurfaceVariant),
          ),
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          if (_ctl.text.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _ctl.clear();
                _runQuery('');
              },
            ),
        ],
      ),
      body: hasQuery ? _Results(query: _query) : _Suggestions(
        examples: _examples,
        onTap: (q) {
          _ctl.text = q;
          _runQuery(q);
        },
      ),
    );
  }
}

class _Suggestions extends StatelessWidget {
  final List<String> examples;
  final ValueChanged<String> onTap;
  const _Suggestions({required this.examples, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome, color: scheme.primary, size: 18),
            const SizedBox(width: 8),
            Text(
              'AI search',
              style: TextStyle(
                fontSize: 12,
                letterSpacing: 1,
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Tell us what you want',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'We turn your sentence into a structured filter — cuisine, dietary, price, popularity. Tap an example to try it.',
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 18),
        for (final e in examples)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onTap(e),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    border: Border.all(
                        color: scheme.outline.withValues(alpha: 0.18)),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded,
                          size: 18, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          e,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Icon(Icons.north_west_rounded,
                          size: 16, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  final String query;
  const _Results({required this.query});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final search = ref.watch(searchProvider(query));
    return search.when(
      loading: () => const LoadingView(message: 'Asking the model…'),
      error: (e, _) => ErrorView(
        title: 'Search failed',
        error: e,
        onRetry: () => ref.invalidate(searchProvider(query)),
      ),
      data: (payload) => _ResultsList(payload: payload),
    );
  }
}

class _ResultsList extends StatelessWidget {
  final SearchPayload payload;
  const _ResultsList({required this.payload});

  @override
  Widget build(BuildContext context) {
    final dishes = payload.dishes;
    final chips = payload.filter.chipLabels;
    return Column(
      children: [
        if (payload.degraded) _DegradedBanner(reason: payload.reason),
        if (chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in chips) _FilterChip(label: c),
              ],
            ),
          ),
        Expanded(
          child: dishes.isEmpty
              ? const EmptyView(
                  icon: Icons.search_off_rounded,
                  title: 'No matches',
                  subtitle:
                      'Try a different query or remove some constraints.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  itemCount: dishes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _DishHit(dish: dishes[i]),
                ),
        ),
      ],
    );
  }
}

/// B2 fix: surface to the user when the LLM call failed and we fell back
/// to a regex extractor. Without this banner the headline "AI search"
/// feature could quietly degrade with no signal.
class _DegradedBanner extends StatelessWidget {
  final String? reason;
  const _DegradedBanner({this.reason});

  String get _hint {
    switch (reason) {
      case 'secret-missing':
        return 'GEMINI_KEY secret not set on the server.';
      case 'bad-shape':
        return 'Gemini returned a malformed response.';
      case null:
        return 'Showing keyword matches.';
      default:
        return reason!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFC7780B).withValues(alpha: 0.12),
        border: Border.all(
            color: const Color(0xFFC7780B).withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline,
              color: Color(0xFFC7780B), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AI is unavailable',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _hint,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  const _FilterChip({required this.label});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: scheme.onPrimaryContainer,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _DishHit extends StatelessWidget {
  final Dish dish;
  const _DishHit({required this.dish});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DishDetailPage(dish: dish),
          ),
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(color: scheme.outline.withValues(alpha: 0.15)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      scheme.primary,
                      Color.lerp(scheme.primary, Colors.black, 0.55) ??
                          scheme.primary,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  dish.name.isNotEmpty
                      ? dish.name.characters.first.toUpperCase()
                      : '•',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dish.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      dish.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (dish.cuisine.isNotEmpty)
                          Text(
                            dish.cuisine,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (dish.spicy) ...[
                          const SizedBox(width: 6),
                          const Icon(
                              Icons.local_fire_department_outlined,
                              size: 12,
                              color: Color(0xFFD62D6B)),
                        ],
                        if (dish.popular) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.trending_up,
                              size: 12, color: Color(0xFFE5783B)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                money(dish.price),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/dish.dart';
import '../../providers/feed_provider.dart';
import '../cart/cart_actions.dart';

class DishDetailPage extends ConsumerWidget {
  final Dish dish;
  const DishDetailPage({super.key, required this.dish});

  String _prettyDietary(String tag) {
    if (tag.isEmpty) return tag;
    return tag
        .split('_')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join('-');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Prefer the live stream so newly-edited fields appear without going back.
    final live = ref.watch(
      dishProvider((rid: dish.restaurantId, did: dish.id)),
    );
    final d = live.asData?.value ?? dish;
    final restaurant = ref
        .watch(restaurantProvider(d.restaurantId))
        .asData
        ?.value;

    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 280,
            stretch: true,
            iconTheme: const IconThemeData(color: Colors.white),
            backgroundColor: scheme.primary,
            flexibleSpace: FlexibleSpaceBar(
              background: _DishHero(dish: d),
              stretchModes: const [StretchMode.zoomBackground],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList.list(
              children: [
                Text(
                  d.name,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: -0.3,
                  ),
                ),
                if (restaurant != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.storefront_outlined,
                          size: 16, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(
                        restaurant.name,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  money(d.price),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                if (d.description.isNotEmpty) ...[
                  Text(
                    d.description,
                    style: const TextStyle(fontSize: 15, height: 1.45),
                  ),
                  const SizedBox(height: 18),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (d.cuisine.isNotEmpty)
                      _Chip(label: d.cuisine, icon: Icons.public),
                    for (final t in d.dietary)
                      _Chip(label: _prettyDietary(t), icon: Icons.eco_outlined),
                    if (d.spicy)
                      const _Chip(
                          label: 'Spicy',
                          icon: Icons.local_fire_department_outlined),
                    if (d.popular)
                      const _Chip(label: 'Popular', icon: Icons.trending_up),
                  ],
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton.icon(
            onPressed: () => addDishToCart(
              context: context,
              ref: ref,
              dish: d,
              restaurantName: restaurant?.name ?? 'Restaurant',
            ),
            icon: const Icon(Icons.add_shopping_cart_rounded),
            label: Text('Add to cart  •  ${money(d.price)}'),
          ),
        ),
      ),
    );
  }
}

class _DishHero extends StatelessWidget {
  final Dish dish;
  const _DishHero({required this.dish});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final letter = dish.name.isNotEmpty ? dish.name.characters.first : '•';
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, Colors.black, 0.55) ?? scheme.primary,
          ],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Container(
              width: 120,
              height: 120,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(32),
              ),
              child: Text(
                letter.toUpperCase(),
                style: const TextStyle(
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData icon;
  const _Chip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

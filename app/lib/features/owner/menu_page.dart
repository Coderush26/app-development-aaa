import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../models/dish.dart';
import '../../providers/owner_provider.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import 'add_dish_page.dart';

class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  void _openEditor(BuildContext context, {Dish? dish}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddDishPage(dishToEdit: dish),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dishes = ref.watch(ownerDishesProvider);
    return Scaffold(
      body: dishes.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (list) {
          if (list.isEmpty) {
            return EmptyView(
              icon: Icons.restaurant_menu_outlined,
              title: 'No dishes yet',
              subtitle: 'Tap + to add your first dish.',
              action: FilledButton.icon(
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
                label: const Text('Add dish'),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _DishRow(
              dish: list[i],
              onTap: () => _openEditor(context, dish: list[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
    );
  }
}

class _DishRow extends StatelessWidget {
  final Dish dish;
  final VoidCallback onTap;
  const _DishRow({required this.dish, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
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
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  dish.name.isNotEmpty
                      ? dish.name.characters.first.toUpperCase()
                      : '•',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onPrimaryContainer,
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
                          fontSize: 15, fontWeight: FontWeight.w700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (dish.cuisine.isNotEmpty)
                          Text(
                            dish.cuisine,
                            style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant),
                          ),
                        if (dish.spicy) ...[
                          const SizedBox(width: 6),
                          const Icon(
                              Icons.local_fire_department_outlined,
                              size: 14,
                              color: Color(0xFFD62D6B)),
                        ],
                        if (dish.popular) ...[
                          const SizedBox(width: 6),
                          const Icon(Icons.trending_up,
                              size: 14, color: Color(0xFFE5783B)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                money(dish.price),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

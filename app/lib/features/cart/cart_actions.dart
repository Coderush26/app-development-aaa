import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/snackbar.dart';
import '../../models/dish.dart';
import '../../providers/cart_provider.dart';

/// Shared "add this dish to the cart" entry point used by the feed, dish
/// detail, and search results. Handles the spec's required confirm-replace
/// dialog when the cart already has items from a different restaurant.
///
/// Returns true if the dish was added (or replaced), false otherwise.
Future<bool> addDishToCart({
  required BuildContext context,
  required WidgetRef ref,
  required Dish dish,
  required String restaurantName,
}) async {
  final cartNotifier = ref.read(cartProvider.notifier);

  if (cartNotifier.isFromDifferentRestaurant(dish)) {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Switch restaurant?'),
        content: Text(
          'Your cart has items from a different restaurant. '
          'Replace them with items from $restaurantName?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Replace cart'),
          ),
        ],
      ),
    );
    if (confirm != true) return false;
    cartNotifier.replaceWithItem(dish, restaurantName: restaurantName);
  } else {
    cartNotifier.addItem(dish, restaurantName: restaurantName);
  }

  HapticFeedback.lightImpact();
  if (context.mounted) {
    showSnack(context, 'Added "${dish.name}" to cart');
  }
  return true;
}

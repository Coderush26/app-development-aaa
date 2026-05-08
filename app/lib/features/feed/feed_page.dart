import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/dish.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/dish_video_tile.dart';
import '../../widgets/empty_view.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import '../cart/cart_actions.dart';
import '../dish/dish_detail_page.dart';

/// Vertical PageView of every dish (collectionGroup).
class FeedPage extends ConsumerStatefulWidget {
  const FeedPage({super.key});
  @override
  ConsumerState<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends ConsumerState<FeedPage> {
  final _pageCtl = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pageCtl.dispose();
    super.dispose();
  }

  void _openDetail(Dish d) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DishDetailPage(dish: d)),
    );
  }

  Future<void> _addToCart(Dish d) async {
    // M5 fix: if the restaurant doc isn't cached yet (cold start of the
    // detail screen), fetch a single snapshot before falling back to a
    // generic name -- avoids a confusing "Restaurant" label in the cart.
    var restaurant =
        ref.read(restaurantProvider(d.restaurantId)).asData?.value;
    restaurant ??= await ref.read(restaurantProvider(d.restaurantId).future);
    final restaurantName = restaurant?.name ?? 'Restaurant';
    if (!mounted) return;
    await addDishToCart(
      context: context,
      ref: ref,
      dish: d,
      restaurantName: restaurantName,
    );
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(dishFeedProvider);
    return ColoredBox(
      color: Colors.black,
      child: feed.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          error: e,
          title: 'Could not load the feed',
          onRetry: () => ref.invalidate(dishFeedProvider),
        ),
        data: (dishes) {
          if (dishes.isEmpty) {
            return const EmptyView(
              icon: Icons.video_library_outlined,
              title: 'No dishes yet',
              subtitle: 'Run the seed script, or ask the owner to add a dish.',
            );
          }
          return PageView.builder(
            controller: _pageCtl,
            scrollDirection: Axis.vertical,
            itemCount: dishes.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) {
              final dish = dishes[i];
              return DishVideoTile(
                dish: dish,
                isActive: i == _index,
                onTap: () => _openDetail(dish),
                onAddToCart: () => _addToCart(dish),
              );
            },
          );
        },
      ),
    );
  }
}

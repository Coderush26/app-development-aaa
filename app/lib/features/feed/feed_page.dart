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

/// Vertical PageView of every dish (collectionGroup), with paginated load
/// and 1-tile-ahead video pre-warming for Instagram-like feel.
class FeedPage extends ConsumerStatefulWidget {
  const FeedPage({super.key});
  @override
  ConsumerState<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends ConsumerState<FeedPage> {
  final _pageCtl = PageController();
  int _index = 0;

  /// How close to the end of the loaded list before we extend the
  /// Firestore window. Keeping this >=2 means the next batch is ready
  /// before the user reaches the last loaded tile.
  static const _loadAheadThreshold = 2;

  @override
  void dispose() {
    _pageCtl.dispose();
    super.dispose();
  }

  void _maybeLoadMore(int loadedCount) {
    if (_index >= loadedCount - _loadAheadThreshold) {
      // Grow the page-size, which re-issues the snapshot with a larger
      // limit. Riverpod auto-disposes the previous subscription.
      final cur = ref.read(feedPageSizeProvider);
      final next = cur + kFeedPageStep;
      // Don't go below current; only grow.
      if (next > cur) {
        ref.read(feedPageSizeProvider.notifier).state = next;
      }
    }
  }

  void _openDetail(Dish d) {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DishDetailPage(dish: d)),
    );
  }

  Future<void> _addToCart(Dish d) async {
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
            // Keep one extra page mounted on each side so videos that have
            // already initialised don't get torn down and re-created on
            // every swipe.
            allowImplicitScrolling: true,
            itemCount: dishes.length,
            onPageChanged: (i) {
              setState(() => _index = i);
              _maybeLoadMore(dishes.length);
            },
            itemBuilder: (_, i) {
              final dish = dishes[i];
              // Pre-warm tiles that are 1 swipe away in either direction.
              final isPrewarm = (i == _index + 1) || (i == _index - 1);
              return DishVideoTile(
                dish: dish,
                isActive: i == _index,
                prewarm: isPrewarm,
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

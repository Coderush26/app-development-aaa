import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../models/order.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../cart/cart_page.dart';
import '../order/customer_orders_page.dart';
import '../order/order_detail_page.dart';
import '../profile/customer_profile_page.dart';
import '../search/search_page.dart';
import 'feed_page.dart';

/// Order ids the user has swiped away from the active-order banner this
/// session. Resets when the app restarts.
final _bannerDismissedProvider =
    StateProvider<Set<String>>((_) => <String>{});

class CustomerHomePage extends ConsumerWidget {
  const CustomerHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartProvider.select((c) => c.totalQty));
    final allActive = ref.watch(customerActiveOrdersProvider).asData?.value ??
        const <FoodOrder>[];
    final dismissed = ref.watch(_bannerDismissedProvider);
    final activeOrders =
        allActive.where((o) => !dismissed.contains(o.id)).toList();
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          const Positioned.fill(child: FeedPage()),
          // Top overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                child: Row(
                  children: [
                    _BrandPill(),
                    const Spacer(),
                    _CircleIconButton(
                      icon: Icons.search_rounded,
                      tooltip: 'AI search',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const SearchPage()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CircleIconButton(
                      icon: Icons.receipt_long_outlined,
                      tooltip: 'Your orders',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => const CustomerOrdersPage()),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _CartButton(count: cartCount),
                    const SizedBox(width: 8),
                    _CircleIconButton(
                      icon: Icons.person_outline,
                      tooltip: 'Profile',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CustomerProfilePage(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Active-order banner — swipe horizontally to dismiss.
          if (activeOrders.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: SafeArea(
                top: false,
                child: Dismissible(
                  key: ValueKey('banner-${activeOrders.first.id}'),
                  direction: DismissDirection.horizontal,
                  onDismissed: (_) {
                    ref
                        .read(_bannerDismissedProvider.notifier)
                        .update((s) => {...s, activeOrders.first.id});
                  },
                  child: _ActiveOrderBanner(order: activeOrders.first),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BrandPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.local_fire_department_rounded,
            color: Colors.white,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(
            K.appName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  const _CircleIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      ),
    );
  }
}

class _CartButton extends StatelessWidget {
  final int count;
  const _CartButton({required this.count});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Cart',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: Colors.black.withValues(alpha: 0.35),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartPage()),
              ),
              customBorder: const CircleBorder(),
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.shopping_bag_outlined,
                    color: Colors.white, size: 20),
              ),
            ),
          ),
          if (count > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.black, width: 1.5),
                ),
                constraints:
                    const BoxConstraints(minWidth: 18, minHeight: 18),
                child: Text(
                  '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveOrderBanner extends StatelessWidget {
  final FoodOrder order;
  const _ActiveOrderBanner({required this.order});

  Color _statusAccent() {
    switch (order.status) {
      case OrderStatus.pending:
        return StatusColor.pending;
      case OrderStatus.confirmed:
        return StatusColor.confirmed;
      case OrderStatus.preparing:
        return StatusColor.preparing;
      case OrderStatus.ready:
        return StatusColor.ready;
      case OrderStatus.outForDelivery:
        return StatusColor.outForDelivery;
      case OrderStatus.delivered:
        return StatusColor.delivered;
      case OrderStatus.cancelled:
        return StatusColor.cancelled;
    }
  }

  IconData _statusIcon() {
    switch (order.status) {
      case OrderStatus.pending:
        return Icons.hourglass_empty_rounded;
      case OrderStatus.confirmed:
        return Icons.check_circle_outline_rounded;
      case OrderStatus.preparing:
        return Icons.restaurant_menu_rounded;
      case OrderStatus.ready:
        return Icons.shopping_bag_outlined;
      case OrderStatus.outForDelivery:
        return Icons.local_shipping_outlined;
      case OrderStatus.delivered:
        return Icons.check_rounded;
      case OrderStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _statusAccent();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OrderDetailPage(orderId: order.id),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Brand.bgElevated,
                accent.withValues(alpha: 0.18),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withValues(alpha: 0.55), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent, width: 1.4),
                ),
                child: Icon(_statusIcon(), color: accent, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order.status.label.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.restaurantName ?? 'Tracking your order',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Brand.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.arrow_forward_rounded, color: accent),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/pricing.dart';
import '../../core/snackbar.dart';
import '../../models/order.dart';
import '../../providers/cart_provider.dart';
import '../../providers/order_provider.dart';
import '../../widgets/breakdown_row.dart';
import '../../widgets/error_view.dart';
import '../../widgets/loading_view.dart';
import 'leave_review_sheet.dart';
import 'order_map.dart';
import 'order_progress_indicator.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  final String orderId;
  const OrderDetailPage({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    if (_cancelling) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel order?'),
        content: const Text(
          'You can only cancel while the order is still pending. After confirmation, only the restaurant can cancel.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _cancelling = true);
    try {
      await ref
          .read(orderServiceProvider)
          .cancelOrder(widget.orderId);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      showSnack(context, 'Order cancelled');
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not cancel: $e', error: true);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(title: const Text('Your order')),
      body: order.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
        data: (o) {
          if (o == null) {
            return const Center(child: Text('Order not found.'));
          }
          return _Body(order: o);
        },
      ),
      bottomNavigationBar: _bottomBar(order),
    );
  }

  Future<void> _leaveReview(FoodOrder o) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => LeaveReviewSheet(order: o),
    );
  }

  /// I11 fix: handle loading + error explicitly so the cancel button doesn't
  /// silently disappear when the stream errors.
  Widget? _bottomBar(AsyncValue<FoodOrder?> order) {
    return order.when(
      loading: () => null,
      error: (_, _) => null,
      data: (o) {
        if (o == null) return null;
        // Delivered: offer a "Rate restaurant" button (bonus feature).
        if (o.status == OrderStatus.delivered) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: FilledButton.icon(
                onPressed: () => _leaveReview(o),
                icon: const Icon(Icons.star_rounded),
                label: const Text('Rate restaurant'),
              ),
            ),
          );
        }
        if (!o.status.canBeCancelledByCustomer) return null;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: OutlinedButton.icon(
              onPressed: _cancelling ? null : _cancel,
              icon: _cancelling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cancel_outlined),
              label: const Text('Cancel order'),
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Body extends StatelessWidget {
  final FoodOrder order;
  const _Body({required this.order});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showMap = order.status == OrderStatus.outForDelivery ||
        order.status == OrderStatus.delivered;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        if (order.restaurantName != null) ...[
          Row(
            children: [
              Icon(Icons.storefront_outlined,
                  size: 16, color: scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  order.restaurantName!,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                'Order #${order.id.substring(0, order.id.length.clamp(0, 6))}',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        OrderProgressIndicator(status: order.status),
        if (showMap) ...[
          const SizedBox(height: 16),
          OrderMap(order: order),
        ],
        const SizedBox(height: 16),
        _SectionLabel('Items'),
        _Card(
          child: Column(
            children: [
              for (final i in order.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        '${i.qty}×',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          i.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(money(i.lineTotal)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionLabel('Summary'),
        _Card(
          child: BreakdownRows(
            breakdown: PricingBreakdown(
              subtotal: order.subtotal,
              deliveryFee: order.deliveryFee,
              serviceFee: order.serviceFee,
              total: order.total,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel(this.label);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 0, 8),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          letterSpacing: 1,
          fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline.withValues(alpha: 0.15)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: child,
    );
  }
}

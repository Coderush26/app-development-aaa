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
import '../../widgets/status_badge.dart';

class OwnerOrderDetail extends ConsumerStatefulWidget {
  final String orderId;
  const OwnerOrderDetail({super.key, required this.orderId});
  @override
  ConsumerState<OwnerOrderDetail> createState() => _OwnerOrderDetailState();
}

class _OwnerOrderDetailState extends ConsumerState<OwnerOrderDetail> {
  bool _busy = false;

  Future<void> _runWithBusy(Future<void> Function() op, String okMsg) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await op();
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      showSnack(context, okMsg);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Failed: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = ref.watch(orderProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(title: const Text('Order')),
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
      bottomNavigationBar: order.when(
        loading: () => null,
        error: (_, _) => null,
        data: (o) => o == null ? null : _ActionBar(
          order: o,
          busy: _busy,
          onAdvance: () => _runWithBusy(
            () async => ref
                .read(orderServiceProvider)
                .advanceOrder(widget.orderId),
            'Status advanced',
          ),
          onCancel: () => _confirmCancel(o),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(FoodOrder o) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: const Text(
          'The customer will be notified that the order is cancelled. '
          'This cannot be undone.',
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
    await _runWithBusy(
      () async => ref
          .read(orderServiceProvider)
          .cancelOrder(widget.orderId),
      'Order cancelled',
    );
  }
}

class _Body extends StatelessWidget {
  final FoodOrder order;
  const _Body({required this.order});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.customerName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    timeAgo(order.createdAt),
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            StatusBadge(status: order.status),
          ],
        ),
        const SizedBox(height: 20),
        _Section(
          title: 'Items',
          child: Column(
            children: [
              for (final i in order.items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${i.qty}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          i.name,
                          style: const TextStyle(fontSize: 15),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        money(i.lineTotal),
                        style:
                            const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Section(
          title: 'Delivery',
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${order.dropoff.lat.toStringAsFixed(4)}, '
                  '${order.dropoff.lng.toStringAsFixed(4)}',
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Section(
          title: 'Payment',
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: BreakdownRows(
              breakdown: PricingBreakdown(
                subtotal: order.subtotal,
                deliveryFee: order.deliveryFee,
                serviceFee: order.serviceFee,
                total: order.total,
              ),
              dense: true,
            ),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline.withValues(alpha: 0.15)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 1,
              fontWeight: FontWeight.w800,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  final FoodOrder order;
  final bool busy;
  final VoidCallback onAdvance;
  final VoidCallback onCancel;
  const _ActionBar({
    required this.order,
    required this.busy,
    required this.onAdvance,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final canAdvance = order.status.canBeAdvancedByOwner;
    final canCancel = order.status.canBeCancelledByOwner;
    if (!canAdvance && !canCancel) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ),
      );
    }
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (canAdvance)
              FilledButton.icon(
                onPressed: busy ? null : onAdvance,
                icon: busy
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Icon(Icons.arrow_forward_rounded),
                label: Text(order.status.advanceLabel ?? 'Advance'),
              ),
            if (canAdvance && canCancel) const SizedBox(height: 8),
            if (canCancel)
              OutlinedButton.icon(
                onPressed: busy ? null : onCancel,
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Cancel order'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

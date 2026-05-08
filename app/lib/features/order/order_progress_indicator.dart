import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../models/order.dart';

class OrderProgressIndicator extends StatelessWidget {
  final OrderStatus status;
  const OrderProgressIndicator({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (status == OrderStatus.cancelled) {
      return _CancelledCard();
    }

    final steps = OrderStatusX.progressSteps;
    final activeIdx = steps.indexOf(status).clamp(0, steps.length - 1);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline.withValues(alpha: 0.18)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (int i = 0; i < steps.length; i++) ...[
                if (i > 0) Expanded(child: _Connector(filled: i <= activeIdx)),
                _Dot(
                  filled: i <= activeIdx,
                  current: i == activeIdx,
                  color: _statusColor(steps[i]),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            status.label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _statusHint(status),
            style: TextStyle(
              fontSize: 13,
              color: scheme.onSurfaceVariant,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(OrderStatus s) {
    switch (s) {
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

  String _statusHint(OrderStatus s) {
    switch (s) {
      case OrderStatus.pending:
        return 'Sent to the kitchen. Waiting for confirmation.';
      case OrderStatus.confirmed:
        return 'The kitchen has accepted your order.';
      case OrderStatus.preparing:
        return 'Your dish is being prepared.';
      case OrderStatus.ready:
        return 'Ready for pickup. A courier is on the way.';
      case OrderStatus.outForDelivery:
        return 'A courier is on the way with your order.';
      case OrderStatus.delivered:
        return 'Delivered. Enjoy!';
      case OrderStatus.cancelled:
        return 'This order was cancelled.';
    }
  }
}

class _Dot extends StatelessWidget {
  final bool filled;
  final bool current;
  final Color color;
  const _Dot({
    required this.filled,
    required this.current,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final size = current ? 18.0 : 12.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: filled ? color : Colors.transparent,
        border: Border.all(color: color, width: 2),
        shape: BoxShape.circle,
        boxShadow: current
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 6,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
    );
  }
}

class _Connector extends StatelessWidget {
  final bool filled;
  const _Connector({required this.filled});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 2.5,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: filled
            ? scheme.primary
            : scheme.outline.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _CancelledCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StatusColor.cancelled.withValues(alpha: 0.1),
        border: Border.all(
            color: StatusColor.cancelled.withValues(alpha: 0.4), width: 1.2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.cancel_outlined, color: StatusColor.cancelled),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Order cancelled',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: StatusColor.cancelled,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'No charge will be made.',
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

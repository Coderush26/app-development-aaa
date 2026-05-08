import 'package:flutter/material.dart';

import '../core/format.dart';
import '../core/pricing.dart';

class BreakdownRows extends StatelessWidget {
  final PricingBreakdown breakdown;
  final bool dense;
  const BreakdownRows({
    super.key,
    required this.breakdown,
    this.dense = false,
  });

  @override
  Widget build(BuildContext context) {
    final padding = dense ? 4.0 : 6.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(context, 'Subtotal', money(breakdown.subtotal), padding),
        _row(context, 'Delivery fee', money(breakdown.deliveryFee), padding),
        _row(context, 'Service fee', money(breakdown.serviceFee), padding),
        Padding(
          padding: EdgeInsets.symmetric(vertical: padding * 1.5),
          child: const Divider(height: 1),
        ),
        _row(
          context,
          'Total',
          money(breakdown.total),
          padding,
          bold: true,
          big: true,
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    String label,
    String value,
    double pad, {
    bool bold = false,
    bool big = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: pad),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: big ? 16 : 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? scheme.onSurface : scheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: big ? 18 : 14,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

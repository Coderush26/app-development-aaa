import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../models/order.dart';

class StatusBadge extends StatelessWidget {
  final OrderStatus status;
  final double size;
  const StatusBadge({super.key, required this.status, this.size = 12});

  Color get _color {
    switch (status) {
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

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: size * 0.85, vertical: size * 0.35),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size * 0.55,
            height: size * 0.55,
            decoration: BoxDecoration(
              color: _color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          SizedBox(width: size * 0.55),
          Text(
            status.label,
            style: TextStyle(
              fontSize: size * 0.95,
              fontWeight: FontWeight.w700,
              color: _color,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}

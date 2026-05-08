import 'package:flutter/material.dart';

import '../core/constants.dart';

/// Pulsing colored dot. Used as a "LIVE" indicator (DESIGN.md §8.1)
/// next to lists that update in real-time — incoming orders, courier
/// position, etc.
class LiveDot extends StatefulWidget {
  final Color color;
  final double size;
  const LiveDot({
    super.key,
    this.color = Brand.accentFlame,
    this.size = 8,
  });

  @override
  State<LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<LiveDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctl;

  @override
  void initState() {
    super.initState();
    _ctl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctl,
      builder: (context, _) {
        // Two halos that fade outward.
        return SizedBox(
          width: widget.size * 3.5,
          height: widget.size * 3.5,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final phase in [0.0, 0.5])
                Builder(builder: (_) {
                  final t = ((_ctl.value + phase) % 1.0);
                  return Opacity(
                    opacity: (1 - t) * 0.55,
                    child: Container(
                      width: widget.size + (widget.size * 2.0 * t),
                      height: widget.size + (widget.size * 2.0 * t),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.color.withValues(alpha: 0.28),
                      ),
                    ),
                  );
                }),
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.6),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

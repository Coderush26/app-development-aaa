import 'package:flutter/material.dart';

/// App-wide constants. Single source of truth for fees, durations, thresholds,
/// and the BiteByte design tokens (mirrors DESIGN.md).
class K {
  K._();

  // Brand
  static const String appName = 'BiteByte';
  static const String tagline = 'Discover. Order. Track.';

  // Fees (must match server-side placeOrder)
  static const double deliveryFee = 50.0;
  static const double servicePct = 0.05;

  // Currency
  static const String currencySymbol = 'Rs';

  // Courier sim
  static const double simSpeedMps = 50.0;

  // UI durations (DESIGN.md §6.1)
  static const Duration instant = Duration(milliseconds: 80);
  static const Duration short = Duration(milliseconds: 150);
  static const Duration mid = Duration(milliseconds: 250);
  static const Duration long = Duration(milliseconds: 400);

  // Map interpolation tick
  static const Duration mapTick = Duration(milliseconds: 100);

  // Visibility threshold for video autoplay
  static const double videoVisibleFraction = 0.6;
}

/// Design tokens — DESIGN.md §2.
class Brand {
  Brand._();

  // Surfaces (dark editorial — DESIGN.md §2.1)
  static const bgPrimary = Color(0xFF0D0D0D);
  static const bgSurface = Color(0xFF161616);
  static const bgElevated = Color(0xFF1F1F1F);
  static const bgGlass = Color(0xB8161616);

  // Brand accents (DESIGN.md §2.2)
  static const accentFlame = Color(0xFFFF4D1C);
  static const accentCitrus = Color(0xFFFFB830);
  static const accentSage = Color(0xFF4ADE80);
  static const accentIce = Color(0xFF38BDF8);
  static const accentViolet = Color(0xFF7C3AED); // Owner mode

  // Text (DESIGN.md §2.3)
  static const textPrimary = Color(0xFFF5F0EB);
  static const textSecondary = Color(0xFFA89F96);
  static const textMuted = Color(0xFF5C5650);
  static const textInverse = Color(0xFF0D0D0D);

  // Hairlines + outlines
  static const outlineSoft = Color(0x14FFFFFF); // rgba(255,255,255,0.08)
  static const outlineHard = Color(0x29FFFFFF); // rgba(255,255,255,0.16)
}

/// Status colours — DESIGN.md §2.4. Mapped 1:1 to OrderStatus.
class StatusColor {
  static const pending = Color(0xFFFFB830); // citrus
  static const confirmed = Color(0xFFFB923C); // amber
  static const preparing = Color(0xFFA78BFA); // violet light
  static const ready = Color(0xFF38BDF8); // ice
  static const outForDelivery = Color(0xFFFF4D1C); // flame
  static const delivered = Color(0xFF4ADE80); // sage
  static const cancelled = Color(0xFF5C5650); // muted
}

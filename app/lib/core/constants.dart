import 'package:flutter/material.dart';

/// App-wide constants. Single source of truth for fees, durations, thresholds.
class K {
  K._();

  // Brand
  static const String appName = 'Bites';
  static const String tagline = 'Discover. Order. Watch it arrive.';

  // Fees (must match server-side placeOrder)
  static const double deliveryFee = 50.0;
  static const double servicePct = 0.05;

  // Currency
  static const String currencySymbol = 'Rs';

  // Courier sim
  static const double simSpeedMps = 50.0; // documented assumption

  // UI durations
  static const Duration short = Duration(milliseconds: 150);
  static const Duration mid = Duration(milliseconds: 300);
  static const Duration long = Duration(milliseconds: 500);

  // Map interpolation tick
  static const Duration mapTick = Duration(milliseconds: 100);

  // Visibility threshold for video autoplay
  static const double videoVisibleFraction = 0.6;
}

class StatusColor {
  static const pending = Color(0xFF9E9E9E);
  static const confirmed = Color(0xFF1976D2);
  static const preparing = Color(0xFFEF6C00);
  static const ready = Color(0xFF00897B);
  static const outForDelivery = Color(0xFF3F51B5);
  static const delivered = Color(0xFF2E7D32);
  static const cancelled = Color(0xFFC62828);
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart.dart';
import '../models/order_item.dart';

/// SharedPreferences-backed persistence for the customer's cart so it
/// survives app restarts. Bumps the key version to invalidate caches when
/// the schema changes.
class CartStorage {
  CartStorage(this._prefs);
  final SharedPreferences _prefs;

  static const _key = 'cart_v1';

  Cart load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return Cart.empty();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final items = ((m['items'] as List?) ?? const [])
          .whereType<Map>()
          .map((it) => OrderItem.fromMap(Map<String, dynamic>.from(it)))
          .toList(growable: false);
      if (items.isEmpty) return Cart.empty();
      return Cart(
        restaurantId: m['restaurantId'] as String?,
        restaurantName: m['restaurantName'] as String?,
        items: items,
      );
    } catch (e, st) {
      debugPrint('CartStorage load failed, starting empty: $e\n$st');
      // Wipe the corrupt blob.
      unawaited(_prefs.remove(_key));
      return Cart.empty();
    }
  }

  Future<void> save(Cart cart) async {
    if (cart.isEmpty) {
      await _prefs.remove(_key);
      return;
    }
    final data = jsonEncode({
      'restaurantId': cart.restaurantId,
      'restaurantName': cart.restaurantName,
      'items': cart.items.map((i) => i.toMap()).toList(),
    });
    await _prefs.setString(_key, data);
  }
}

void unawaited(Future<void> _) {}

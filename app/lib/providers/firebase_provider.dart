import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Region-scoped FirebaseFunctions singleton. Lives in its own file so
/// services / providers that need it don't have to import unrelated cart
/// code (M3 fix).
final firebaseFunctionsProvider = Provider<FirebaseFunctions>(
  (_) => FirebaseFunctions.instanceFor(region: 'asia-south1'),
);

/// SharedPreferences singleton, eagerly initialised in `main.dart` so any
/// Notifier that needs sync access to disk-backed state can `ref.read` it
/// during `build()`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.overrides '
    'in main.dart with a real SharedPreferences instance.',
  ),
);

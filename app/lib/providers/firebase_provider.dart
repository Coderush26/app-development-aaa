import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Region-scoped FirebaseFunctions singleton. Lives in its own file so
/// services / providers that need it don't have to import unrelated cart
/// code (M3 fix).
final firebaseFunctionsProvider = Provider<FirebaseFunctions>(
  (_) => FirebaseFunctions.instanceFor(region: 'asia-south1'),
);

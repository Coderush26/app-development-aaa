import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/profile_service.dart';
import 'firebase_provider.dart';

final profileServiceProvider = Provider<ProfileService>(
  (ref) => ProfileService(ref.watch(firebaseFunctionsProvider)),
);

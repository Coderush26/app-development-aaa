import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/fcm_service.dart';
import 'auth_provider.dart';

final fcmServiceProvider = Provider<FcmService>(
  (_) => FcmService(FirebaseAuth.instance, FirebaseFirestore.instance),
);

/// One-shot side-effect: when a user is signed in, register their FCM
/// token. Watch this from the AuthGate to wire it up.
final fcmRegistrarProvider = Provider<void>((ref) {
  final auth = ref.watch(authStateProvider).asData?.value;
  if (auth == null) return;
  // Fire and forget; FcmService logs but never throws.
  ref.read(fcmServiceProvider).registerForCurrentUser();
});

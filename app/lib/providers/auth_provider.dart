import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => AuthService(FirebaseAuth.instance),
);

/// Stream of the FirebaseAuth user. Emits null when signed out.
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authServiceProvider).authStateChanges(),
);

/// Stream of the AppUser doc that mirrors the signed-in user. Emits null
/// when signed out, or while the user doc has not yet been created.
final appUserProvider = StreamProvider<AppUser?>((ref) {
  final auth = ref.watch(authStateProvider).asData?.value;
  if (auth == null) return Stream<AppUser?>.value(null);
  return FirebaseFirestore.instance
      .doc('users/${auth.uid}')
      .snapshots()
      .map((d) => d.exists ? AppUser.fromDoc(d) : null);
});

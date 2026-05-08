import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Asks for notification permission, captures the FCM token, and writes
/// it onto the signed-in user's Firestore profile so the
/// onOrderStatusChange Cloud Function can target this device.
///
/// Idempotent: safe to call multiple times. If permission is denied the
/// method exits silently (we don't want to nag).
class FcmService {
  FcmService(this._auth, this._db);
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  static bool _initialised = false;

  Future<void> registerForCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final messaging = FirebaseMessaging.instance;

      if (!_initialised) {
        // Foreground messages: ask the OS to draw the notification heads-up
        // even when the app is open.
        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
        _initialised = true;
      }

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return;

      await _db.doc('users/${user.uid}').update({'fcmToken': token});

      // Refresh the token if the OS rotates it.
      messaging.onTokenRefresh.listen((newToken) async {
        final u = _auth.currentUser;
        if (u != null) {
          await _db
              .doc('users/${u.uid}')
              .update({'fcmToken': newToken})
              .catchError((_) {});
        }
      });
    } catch (e, st) {
      debugPrint('FCM register failed (non-fatal): $e\n$st');
    }
  }

  /// Best-effort cleanup on sign-out so the previous user doesn't keep
  /// receiving notifications on this device.
  Future<void> clearForUser(String uid) async {
    try {
      await _db.doc('users/$uid').update({'fcmToken': null});
    } catch (_) {}
  }
}

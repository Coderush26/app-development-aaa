import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e, st) {
    if (kDebugMode) debugPrint('Firebase init failed: $e\n$st');
    runApp(_BootError(error: e));
    return;
  }

  // App Check is non-fatal — a MissingPluginException happens on hot restart
  // before a full rebuild registers the native plugin.
  try {
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode
          ? AndroidProvider.debug
          : AndroidProvider.playIntegrity,
    );
  } catch (e) {
    if (kDebugMode) debugPrint('AppCheck activate skipped: $e');
  }

  runApp(const ProviderScope(child: App()));
}

/// Renders before any provider scope exists, so it must not depend on Riverpod.
class _BootError extends StatelessWidget {
  final Object error;
  const _BootError({required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.redAccent),
                const SizedBox(height: 12),
                const Text(
                  'Firebase failed to initialize.',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Run `flutterfire configure` from the app/ directory and '
                  'try again. firebase_options.dart is currently a placeholder.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text('$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      color: Colors.black54,
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

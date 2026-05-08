import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'features/auth/login_page.dart';
import 'features/auth/splash_page.dart';
import 'features/feed/customer_home_page.dart';
import 'features/owner/owner_home_page.dart';
import 'models/app_user.dart';
import 'providers/auth_provider.dart';
import 'providers/fcm_provider.dart';
import 'widgets/error_view.dart';

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: K.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const AuthGate(),
    );
  }
}

/// Watches auth + user-doc and routes to the right root widget.
/// Order:
///  - If auth state is loading      -> Splash
///  - If signed out                 -> LoginPage
///  - If signed in, user doc loading-> Splash
///  - If signed in, user doc errored-> ErrorView (with sign-out)
///  - If signed in, user doc null   -> "Profile missing" message + sign-out
///  - If signed in, role=customer   -> CustomerHomePage
///  - If signed in, role=owner      -> OwnerHomePage
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the FCM token registered while signed in. The provider observes
    // authStateProvider internally, so this is a one-line side-effect.
    ref.watch(fcmRegistrarProvider);
    final auth = ref.watch(authStateProvider);

    return auth.when(
      loading: () => const SplashPage(),
      error: (e, _) => Scaffold(body: ErrorView(error: e)),
      data: (firebaseUser) {
        if (firebaseUser == null) return const LoginPage();

        final userDoc = ref.watch(appUserProvider);
        return userDoc.when(
          loading: () => const SplashPage(),
          error: (e, _) => _ProfileError(error: e),
          data: (appUser) {
            if (appUser == null) {
              return const _ProfileMissing();
            }
            switch (appUser.role) {
              case UserRole.owner:
                return const OwnerHomePage();
              case UserRole.customer:
                return const CustomerHomePage();
            }
          },
        );
      },
    );
  }
}

class _ProfileError extends ConsumerWidget {
  final Object error;
  const _ProfileError({required this.error});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: ErrorView(
        title: 'Could not load profile',
        error: error,
        onRetry: () => ref.invalidate(appUserProvider),
      ),
    );
  }
}

class _ProfileMissing extends ConsumerWidget {
  const _ProfileMissing();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Center(
          child: Text(
            'Your account exists in Auth but has no profile document yet.\n'
            'Create users/{your_uid} in Firestore with a "role" field '
            '(\'customer\' or \'owner\') and try again.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

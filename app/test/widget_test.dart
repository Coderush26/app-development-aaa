// Smoke test: verify the splash widget renders. We don't init Firebase here
// because that requires real platform plugins.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:food_app/features/auth/splash_page.dart';

void main() {
  testWidgets('splash renders brand', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashPage()));
    expect(find.text('BiteByte'), findsOneWidget);
  });
}

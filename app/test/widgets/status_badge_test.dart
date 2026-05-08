import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/order.dart';
import 'package:food_app/widgets/status_badge.dart';

void main() {
  group('StatusBadge', () {
    for (final status in OrderStatus.values) {
      testWidgets('renders the label for ${status.name}', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(child: StatusBadge(status: status)),
            ),
          ),
        );
        expect(find.text(status.label), findsOneWidget);
      });
    }
  });
}

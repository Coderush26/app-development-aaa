import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/dish.dart';
import 'package:food_app/widgets/dish_video_tile.dart';
import 'package:visibility_detector/visibility_detector.dart';

const _dish = Dish(
  id: 'd1',
  restaurantId: 'demo-rest',
  name: 'Spicy Karahi',
  description: 'Hot and bothered.',
  price: 850,
  videoUrl: 'REPLACE_WITH_PUBLIC_VIDEO_URL_1', // placeholder => no controller
  cuisine: 'pakistani',
  dietary: ['halal'],
  spicy: true,
  popular: true,
  orderCount: 312,
);

void main() {
  setUpAll(() {
    // Make VisibilityDetector fire synchronously so it doesn't leak a timer
    // past widget-tree teardown in tests.
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
  });

  testWidgets('renders dish info, no video controller for placeholder URL',
      (tester) async {
    var addCalls = 0;
    var tapCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DishVideoTile(
            dish: _dish,
            isActive: true,
            onTap: () => tapCalls++,
            onAddToCart: () => addCalls++,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Spicy Karahi'), findsOneWidget);
    expect(find.text('Hot and bothered.'), findsOneWidget);
    expect(find.text('Rs 850'), findsOneWidget);
    expect(find.text('SPICY'), findsOneWidget);
    expect(find.text('POPULAR'), findsOneWidget);
    // Placeholder shows the message because the URL isn't playable.
    expect(find.text('Video coming soon'), findsOneWidget);

    await tester.tap(find.text('Add to cart'));
    expect(addCalls, 1);
    expect(tapCalls, 0);
  });
}

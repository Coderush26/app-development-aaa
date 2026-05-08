import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/dish.dart';

void main() {
  group('Dish.fromMap', () {
    test('parses every field with explicit restaurantId', () {
      final dish = Dish.fromMap(
        id: 'd1',
        restaurantId: 'demo-rest',
        data: const {
          'name': 'Spicy Karahi',
          'description': 'Hot and bothered.',
          'price': 850,
          'videoUrl': 'https://cdn.example.com/d1.mp4',
          'cuisine': 'pakistani',
          'dietary': ['halal'],
          'spicy': true,
          'popular': true,
          'orderCount': 312,
        },
      );
      expect(dish.id, 'd1');
      expect(dish.restaurantId, 'demo-rest');
      expect(dish.name, 'Spicy Karahi');
      expect(dish.price, 850);
      expect(dish.dietary, ['halal']);
      expect(dish.spicy, isTrue);
      expect(dish.popular, isTrue);
      expect(dish.orderCount, 312);
      expect(dish.hasPlayableVideo, isTrue);
    });

    test('falls back to defaults on missing fields', () {
      final dish =
          Dish.fromMap(id: 'x', restaurantId: '', data: const {});
      expect(dish.name, 'Untitled');
      expect(dish.price, 0);
      expect(dish.dietary, isEmpty);
      expect(dish.hasPlayableVideo, isFalse);
    });

    test('hasPlayableVideo rejects placeholder strings', () {
      final dish = Dish.fromMap(
        id: 'p',
        restaurantId: 'r',
        data: const {'videoUrl': 'REPLACE_WITH_PUBLIC_VIDEO_URL_1'},
      );
      expect(dish.hasPlayableVideo, isFalse);
    });

    test('explicit restaurantId in data overrides parameter fallback', () {
      final dish = Dish.fromMap(
        id: 'd1',
        restaurantId: 'fallback-rest',
        data: const {'restaurantId': 'real-rest'},
      );
      expect(dish.restaurantId, 'real-rest');
    });

    test('numeric price serialized as int still parsed as double', () {
      final dish = Dish.fromMap(
        id: 'd1',
        restaurantId: 'r',
        data: const {'price': 450},
      );
      expect(dish.price, 450.0);
      expect(dish.price, isA<double>());
    });
  });
}

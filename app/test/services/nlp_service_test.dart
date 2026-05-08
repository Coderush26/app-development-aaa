import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/services/nlp_service.dart';

void main() {
  group('NlpFilter.fromMap', () {
    test('parses every Gemini-shaped field', () {
      final f = NlpFilter.fromMap(const {
        'cuisine': 'japanese',
        'dietary': ['gluten_free'],
        'price_min': null,
        'price_max': 500,
        'spicy': true,
        'popular': null,
        'near_me': null,
        'free_text': 'sushi',
      });
      expect(f.cuisine, 'japanese');
      expect(f.dietary, ['gluten_free']);
      expect(f.priceMax, 500);
      expect(f.spicy, isTrue);
      expect(f.freeText, 'sushi');
    });

    test('handles missing keys gracefully', () {
      final f = NlpFilter.fromMap(const {});
      expect(f.cuisine, isNull);
      expect(f.dietary, isEmpty);
      expect(f.priceMax, isNull);
      expect(f.spicy, isNull);
      expect(f.chipLabels, isEmpty);
    });

    test('chipLabels show every active constraint', () {
      final f = NlpFilter.fromMap(const {
        'cuisine': 'italian',
        'dietary': ['vegetarian', 'gluten_free'],
        'price_max': 800,
        'spicy': true,
        'popular': true,
      });
      expect(
        f.chipLabels,
        containsAll([
          'italian',
          'vegetarian',
          'gluten-free',
          'spicy',
          'popular',
          '< Rs 800',
        ]),
      );
    });
  });
}

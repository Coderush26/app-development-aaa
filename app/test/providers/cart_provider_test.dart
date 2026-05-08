import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_app/models/cart.dart';
import 'package:food_app/models/dish.dart';
import 'package:food_app/providers/cart_provider.dart';
import 'package:food_app/providers/firebase_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _karahi = Dish(
  id: 'd1',
  restaurantId: 'rest-A',
  name: 'Spicy Karahi',
  description: '',
  price: 850,
  videoUrl: '',
  cuisine: 'pakistani',
  dietary: ['halal'],
  spicy: true,
  popular: true,
  orderCount: 0,
);

const _biryani = Dish(
  id: 'd2',
  restaurantId: 'rest-A',
  name: 'Biryani',
  description: '',
  price: 450,
  videoUrl: '',
  cuisine: 'pakistani',
  dietary: ['vegetarian', 'halal'],
  spicy: true,
  popular: true,
  orderCount: 0,
);

const _sushi = Dish(
  id: 'd3',
  restaurantId: 'rest-B',
  name: 'Sushi Platter',
  description: '',
  price: 1200,
  videoUrl: '',
  cuisine: 'japanese',
  dietary: ['gluten_free'],
  spicy: false,
  popular: false,
  orderCount: 0,
);

ProviderContainer _container(SharedPreferences prefs) => ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
Cart _cart(ProviderContainer c) => c.read(cartProvider);
CartNotifier _notifier(ProviderContainer c) => c.read(cartProvider.notifier);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('CartNotifier', () {
    test('starts empty', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      expect(_cart(c).isEmpty, isTrue);
      expect(_cart(c).totalQty, 0);
      expect(_cart(c).restaurantId, isNull);
    });

    test('addItem appends a new line and stamps the restaurant', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      expect(_cart(c).items, hasLength(1));
      expect(_cart(c).items.first.dishId, 'd1');
      expect(_cart(c).restaurantId, 'rest-A');
      expect(_cart(c).restaurantName, 'Demo Diner');
      expect(_cart(c).totalQty, 1);
    });

    test('addItem of same dish increments existing line', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      expect(_cart(c).items, hasLength(1));
      expect(_cart(c).items.first.qty, 2);
      expect(_cart(c).totalQty, 2);
    });

    test('isFromDifferentRestaurant flags a cross-restaurant add', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      expect(_notifier(c).isFromDifferentRestaurant(_biryani), isFalse);
      expect(_notifier(c).isFromDifferentRestaurant(_sushi), isTrue);
    });

    test('replaceWithItem wipes prior cart and starts fresh', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      _notifier(c).addItem(_biryani, restaurantName: 'Demo Diner');
      expect(_cart(c).totalQty, 2);

      _notifier(c).replaceWithItem(_sushi, restaurantName: 'Sushi Spot');
      expect(_cart(c).items, hasLength(1));
      expect(_cart(c).restaurantId, 'rest-B');
      expect(_cart(c).restaurantName, 'Sushi Spot');
      expect(_cart(c).totalQty, 1);
    });

    test('increment / decrement adjust line qty without dropping below zero',
        () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      _notifier(c).increment('d1');
      _notifier(c).increment('d1');
      expect(_cart(c).items.first.qty, 3);

      _notifier(c).decrement('d1');
      expect(_cart(c).items.first.qty, 2);
      _notifier(c).decrement('d1');
      _notifier(c).decrement('d1'); // would go to 0 -> remove
      expect(_cart(c).isEmpty, isTrue);
      expect(_cart(c).restaurantId, isNull);
    });

    test('remove drops the line entirely; cart becomes empty if last line', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      _notifier(c).addItem(_biryani, restaurantName: 'Demo Diner');
      _notifier(c).remove('d1');
      expect(_cart(c).items, hasLength(1));
      expect(_cart(c).items.first.dishId, 'd2');

      _notifier(c).remove('d2');
      expect(_cart(c).isEmpty, isTrue);
    });

    test('pricing uses the shared breakdown(): subtotal + 50 + 5%', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner'); // 850
      _notifier(c).addItem(_biryani, restaurantName: 'Demo Diner'); // 450
      final p = _cart(c).pricing;
      expect(p.subtotal, 1300);
      expect(p.deliveryFee, 50);
      // round(1300 * 0.05) = 65
      expect(p.serviceFee, 65);
      expect(p.total, 1300 + 50 + 65);
    });

    test('clear() resets to empty', () {
      final c = _container(prefs);
      addTearDown(c.dispose);
      _notifier(c).addItem(_karahi, restaurantName: 'Demo Diner');
      _notifier(c).clear();
      expect(_cart(c).isEmpty, isTrue);
      expect(_cart(c).restaurantId, isNull);
    });

    test('persists across container disposes (simulates app restart)',
        () async {
      // Container 1 -- add items, then dispose
      final c1 = _container(prefs);
      _notifier(c1).addItem(_karahi, restaurantName: 'Demo Diner');
      _notifier(c1).addItem(_biryani, restaurantName: 'Demo Diner');
      _notifier(c1).increment('d1'); // qty=2
      expect(_cart(c1).totalQty, 3);
      // Allow listenSelf save callback to flush.
      await Future<void>.delayed(Duration.zero);
      c1.dispose();

      // Container 2 -- a fresh container reading from the SAME prefs.
      final c2 = _container(prefs);
      addTearDown(c2.dispose);
      expect(_cart(c2).restaurantId, 'rest-A');
      expect(_cart(c2).restaurantName, 'Demo Diner');
      expect(_cart(c2).items, hasLength(2));
      expect(_cart(c2).totalQty, 3);
    });

    test('clearing the cart wipes the persisted blob too', () async {
      final c1 = _container(prefs);
      _notifier(c1).addItem(_karahi, restaurantName: 'Demo Diner');
      await Future<void>.delayed(Duration.zero);
      _notifier(c1).clear();
      await Future<void>.delayed(Duration.zero);
      c1.dispose();

      final c2 = _container(prefs);
      addTearDown(c2.dispose);
      expect(_cart(c2).isEmpty, isTrue);
    });
  });
}

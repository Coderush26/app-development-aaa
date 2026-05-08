import 'package:cloud_firestore/cloud_firestore.dart';

class Dish {
  final String id;
  final String restaurantId;
  final String name;
  final String description;
  final double price;
  final String videoUrl;
  final String cuisine;
  final List<String> dietary;
  final bool spicy;
  final bool popular;
  final int orderCount;

  const Dish({
    required this.id,
    required this.restaurantId,
    required this.name,
    required this.description,
    required this.price,
    required this.videoUrl,
    required this.cuisine,
    required this.dietary,
    required this.spicy,
    required this.popular,
    required this.orderCount,
  });

  /// Pure-map factory so tests don't need to mock Firestore.
  /// M7 fix: parent path wins over `data['restaurantId']` so a doc that's
  /// been duplicated between restaurants can't misattribute itself.
  factory Dish.fromMap({
    required String id,
    required String restaurantId,
    required Map<String, dynamic> data,
  }) {
    return Dish(
      id: id,
      restaurantId: restaurantId.isNotEmpty
          ? restaurantId
          : (data['restaurantId'] as String? ?? ''),
      name: data['name'] as String? ?? 'Untitled',
      description: data['description'] as String? ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      videoUrl: data['videoUrl'] as String? ?? '',
      cuisine: data['cuisine'] as String? ?? '',
      dietary: ((data['dietary'] as List?) ?? const [])
          .whereType<String>()
          .toList(growable: false),
      spicy: data['spicy'] as bool? ?? false,
      popular: data['popular'] as bool? ?? false,
      orderCount: (data['orderCount'] as num?)?.toInt() ?? 0,
    );
  }

  factory Dish.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final parentRid = doc.reference.parent.parent?.id ?? '';
    return Dish.fromMap(
      id: doc.id,
      restaurantId: parentRid,
      data: data,
    );
  }

  /// True when the videoUrl is a fully-qualified network URL we can actually
  /// pass to VideoPlayerController.networkUrl().
  bool get hasPlayableVideo =>
      videoUrl.isNotEmpty &&
      (videoUrl.startsWith('http://') || videoUrl.startsWith('https://'));
}

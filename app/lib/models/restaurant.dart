import 'package:cloud_firestore/cloud_firestore.dart';

import 'geo_pt.dart';

class Restaurant {
  final String id;
  final String ownerId;
  final String name;
  final GeoPt location;
  final String? description;
  final String? coverImage;

  const Restaurant({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.location,
    this.description,
    this.coverImage,
  });

  factory Restaurant.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return Restaurant(
      id: doc.id,
      ownerId: m['ownerId'] as String? ?? '',
      name: m['name'] as String? ?? 'Restaurant',
      location: GeoPt.fromAny(m['location'] ?? const {'lat': 0.0, 'lng': 0.0}),
      description: m['description'] as String?,
      coverImage: m['coverImage'] as String?,
    );
  }
}

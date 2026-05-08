import 'package:cloud_firestore/cloud_firestore.dart';
import 'geo_pt.dart';

enum UserRole { customer, owner }

class SavedAddress {
  final String label;
  final GeoPt point;
  final String? line;

  const SavedAddress({required this.label, required this.point, this.line});

  factory SavedAddress.fromMap(Map<String, dynamic> m) => SavedAddress(
        label: m['label'] as String? ?? 'Home',
        point: GeoPt.fromAny(m['point'] ?? {'lat': m['lat'], 'lng': m['lng']}),
        line: m['line'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'label': label,
        'point': point.toMap(),
        if (line != null) 'line': line,
      };
}

class AppUser {
  final String uid;
  final UserRole role;
  final String name;
  final String? restaurantId;
  final List<SavedAddress> addresses;
  final String? fcmToken;

  const AppUser({
    required this.uid,
    required this.role,
    required this.name,
    this.restaurantId,
    this.addresses = const [],
    this.fcmToken,
  });

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    final roleStr = (m['role'] as String?)?.toLowerCase() ?? 'customer';
    return AppUser(
      uid: doc.id,
      role: roleStr == 'owner' ? UserRole.owner : UserRole.customer,
      name: m['name'] as String? ?? 'User',
      restaurantId: m['restaurantId'] as String?,
      addresses: ((m['addresses'] as List?) ?? [])
          .whereType<Map>()
          .map((e) => SavedAddress.fromMap(Map<String, dynamic>.from(e)))
          .toList(),
      fcmToken: m['fcmToken'] as String?,
    );
  }

  bool get isOwner => role == UserRole.owner;
  bool get isCustomer => role == UserRole.customer;
}

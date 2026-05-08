import 'package:cloud_firestore/cloud_firestore.dart';

class Courier {
  final String id;
  final String name;
  final String vehicle;

  const Courier({required this.id, required this.name, required this.vehicle});

  factory Courier.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return Courier(
      id: doc.id,
      name: m['name'] as String? ?? 'Courier',
      vehicle: m['vehicle'] as String? ?? 'Bike',
    );
  }
}

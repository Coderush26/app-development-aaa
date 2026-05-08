/// Plain lat/lng pair used at every layer (model, Firestore map, Google Maps).
class GeoPt {
  final double lat;
  final double lng;

  const GeoPt(this.lat, this.lng);

  Map<String, dynamic> toMap() => {'lat': lat, 'lng': lng};

  factory GeoPt.fromMap(Map<String, dynamic> m) =>
      GeoPt((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble());

  factory GeoPt.fromAny(dynamic v) {
    if (v is GeoPt) return v;
    if (v is Map) return GeoPt.fromMap(Map<String, dynamic>.from(v));
    throw ArgumentError('Cannot parse GeoPt from $v');
  }

  @override
  String toString() => 'GeoPt($lat, $lng)';
}

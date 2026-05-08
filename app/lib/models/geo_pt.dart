/// Plain lat/lng pair used at every layer (model, Firestore map, Google Maps).
class GeoPt {
  final double lat;
  final double lng;

  const GeoPt(this.lat, this.lng)
      : assert(lat >= -90 && lat <= 90, 'lat must be within [-90, 90]'),
        assert(lng >= -180 && lng <= 180, 'lng must be within [-180, 180]');

  Map<String, dynamic> toMap() => {'lat': lat, 'lng': lng};

  factory GeoPt.fromMap(Map<String, dynamic> m) {
    final lat = (m['lat'] as num?)?.toDouble();
    final lng = (m['lng'] as num?)?.toDouble();
    if (lat == null || lng == null || !lat.isFinite || !lng.isFinite) {
      throw ArgumentError('GeoPt requires finite lat+lng, got: $m');
    }
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      throw ArgumentError('GeoPt out of range: lat=$lat lng=$lng');
    }
    return GeoPt(lat, lng);
  }

  factory GeoPt.fromAny(dynamic v) {
    if (v is GeoPt) return v;
    if (v is Map) return GeoPt.fromMap(Map<String, dynamic>.from(v));
    throw ArgumentError('Cannot parse GeoPt from $v');
  }

  @override
  bool operator ==(Object other) =>
      other is GeoPt && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPt($lat, $lng)';
}

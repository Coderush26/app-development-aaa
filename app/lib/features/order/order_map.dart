import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants.dart';
import '../../core/geo.dart';
import '../../models/geo_pt.dart';
import '../../models/order.dart';
import 'courier_sheet.dart';

/// Displays pickup, dropoff, and (when out_for_delivery) a courier marker
/// whose position is computed deterministically from
/// (now - dispatchedAt) * simSpeedMps. Re-renders every K.mapTick (~100 ms)
/// for smooth motion. Clamps at the dropoff.
///
/// I5 note: we intentionally do NOT render `order.courierPos` from Firestore;
/// the time-based interpolation gives smoother motion and a single source of
/// truth (server's `dispatchedAt`). The CF still updates `courierPos` so
/// historical inspection / future server-only viewers can see the path.
///
/// I7 fix: the 100ms ticker is paused when the app is backgrounded.
class OrderMap extends StatefulWidget {
  final FoodOrder order;
  const OrderMap({super.key, required this.order});

  @override
  State<OrderMap> createState() => _OrderMapState();
}

class _OrderMapState extends State<OrderMap> with WidgetsBindingObserver {
  final Completer<GoogleMapController> _ctl = Completer();
  Timer? _ticker;
  GeoPt? _courierPos;
  // M4 fix: remember the last non-zero bearing so the marker doesn't snap to
  // north when the courier reaches the dropoff (atan2(0,0) returns 0).
  double _lastBearing = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshCourier();
    _maybeStartTicker();
  }

  @override
  void didUpdateWidget(covariant OrderMap old) {
    super.didUpdateWidget(old);
    if (widget.order.status != old.order.status ||
        widget.order.dispatchedAt != old.order.dispatchedAt) {
      _refreshCourier();
      _maybeStartTicker();
      _fitCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _refreshCourier();
        _maybeStartTicker();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _ticker?.cancel();
        _ticker = null;
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    super.dispose();
  }

  void _maybeStartTicker() {
    _ticker?.cancel();
    if (widget.order.status == OrderStatus.outForDelivery) {
      _ticker = Timer.periodic(K.mapTick, (_) => _refreshCourier());
    }
  }

  void _refreshCourier() {
    final o = widget.order;
    GeoPt? next;
    if (o.status == OrderStatus.outForDelivery && o.dispatchedAt != null) {
      next = currentPosFromTime(
        pickup: o.pickup,
        dropoff: o.dropoff,
        dispatchedAt: o.dispatchedAt!,
        speedMps: o.simSpeedMps,
      );
    } else if (o.status == OrderStatus.delivered) {
      next = o.dropoff;
    } else {
      next = null;
    }
    if (!mounted) return;
    if (next == _courierPos) return; // GeoPt has value equality
    setState(() {
      _courierPos = next;
      // Update bearing only when the marker actually moved a meaningful amount.
      if (next != null && next != o.dropoff) {
        _lastBearing = bearingDeg(next, o.dropoff);
      }
    });
  }

  Future<void> _fitCamera() async {
    if (!_ctl.isCompleted) return;
    final c = await _ctl.future;
    final p = widget.order.pickup;
    final d = widget.order.dropoff;
    final sw = LatLng(
      p.lat < d.lat ? p.lat : d.lat,
      p.lng < d.lng ? p.lng : d.lng,
    );
    final ne = LatLng(
      p.lat > d.lat ? p.lat : d.lat,
      p.lng > d.lng ? p.lng : d.lng,
    );
    try {
      await c.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(southwest: sw, northeast: ne),
          72,
        ),
      );
    } catch (e, st) {
      debugPrint('OrderMap fit camera failed: $e\n$st');
    }
  }

  void _showCourierSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => CourierSheet(order: widget.order),
    );
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final p = LatLng(o.pickup.lat, o.pickup.lng);
    final d = LatLng(o.dropoff.lat, o.dropoff.lng);

    final markers = <Marker>{
      Marker(
        markerId: const MarkerId('pickup'),
        position: p,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
        infoWindow: InfoWindow(title: o.restaurantName ?? 'Restaurant'),
      ),
      Marker(
        markerId: const MarkerId('dropoff'),
        position: d,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: const InfoWindow(title: 'Delivery address'),
      ),
    };
    if (_courierPos != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('courier'),
          position: LatLng(_courierPos!.lat, _courierPos!.lng),
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
          rotation: _lastBearing,
          anchor: const Offset(0.5, 0.5),
          flat: true,
          onTap: _showCourierSheet,
          infoWindow: InfoWindow(
            title: o.courierName ?? 'Courier',
            snippet: o.courierVehicle,
            onTap: _showCourierSheet,
          ),
        ),
      );
    }

    final polylines = <Polyline>{
      Polyline(
        polylineId: const PolylineId('route'),
        points: [p, d],
        color: Theme.of(context).colorScheme.primary,
        width: 3,
        patterns: [PatternItem.dash(20), PatternItem.gap(10)],
      ),
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 320,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng((p.latitude + d.latitude) / 2,
                (p.longitude + d.longitude) / 2),
            zoom: 13,
          ),
          markers: markers,
          polylines: polylines,
          myLocationButtonEnabled: false,
          mapToolbarEnabled: false,
          zoomControlsEnabled: false,
          compassEnabled: false,
          onMapCreated: (c) {
            if (!_ctl.isCompleted) _ctl.complete(c);
            _fitCamera();
          },
        ),
      ),
    );
  }
}

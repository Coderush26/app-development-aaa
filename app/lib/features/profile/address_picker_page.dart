import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/location.dart';
import '../../core/snackbar.dart';
import '../../models/geo_pt.dart';

/// InDrive-style address picker: full-screen map, fixed pin in the screen
/// centre, drag/zoom the map to position the pin where you want.
///
/// Returns a [PickedAddress] on Confirm, or null on Cancel.
class AddressPickerPage extends StatefulWidget {
  final GeoPt? initial;
  final String? initialLabel;
  final String title;
  const AddressPickerPage({
    super.key,
    this.initial,
    this.initialLabel,
    this.title = 'Pick location',
  });

  @override
  State<AddressPickerPage> createState() => _AddressPickerPageState();
}

class PickedAddress {
  final GeoPt point;
  final String label;
  const PickedAddress({required this.point, required this.label});
}

class _AddressPickerPageState extends State<AddressPickerPage> {
  final Completer<GoogleMapController> _ctl = Completer();
  late TextEditingController _labelCtl;
  GeoPt _current = const GeoPt(24.8607, 67.0011);
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _labelCtl = TextEditingController(text: widget.initialLabel ?? 'Home');
    if (widget.initial != null) _current = widget.initial!;
  }

  @override
  void dispose() {
    _labelCtl.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final loc = await getCurrentLocationOrDefault();
      final c = await _ctl.future;
      await c.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(loc.lat, loc.lng), 16),
      );
      setState(() => _current = loc);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, 'Could not get location: $e', error: true);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _onCameraMove(CameraPosition pos) {
    _current = GeoPt(pos.target.latitude, pos.target.longitude);
  }

  void _onCameraIdle() {
    if (mounted) setState(() {});
  }

  void _confirm() {
    final label = _labelCtl.text.trim();
    if (label.isEmpty) {
      showSnack(context, 'Give the address a label like "Home".', error: true);
      return;
    }
    Navigator.of(context).pop(PickedAddress(point: _current, label: label));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          // Layer 1: the map
          Positioned.fill(
            child: GoogleMap(
              initialCameraPosition: CameraPosition(
                target: LatLng(_current.lat, _current.lng),
                zoom: 15,
              ),
              onMapCreated: (c) {
                if (!_ctl.isCompleted) _ctl.complete(c);
              },
              onCameraMove: _onCameraMove,
              onCameraIdle: _onCameraIdle,
              myLocationEnabled: true,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
              compassEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),
          // Layer 2: fixed centre pin (does NOT move with the map)
          IgnorePointer(
            child: Center(
              child: Padding(
                // Lift the icon up so the bottom of the pin is the centre.
                padding: const EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_on,
                  size: 48,
                  color: scheme.primary,
                  shadows: const [
                    Shadow(
                      offset: Offset(0, 2),
                      blurRadius: 4,
                      color: Color(0x55000000),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Layer 3: "use my current location" floating button (top-right)
          Positioned(
            top: 12,
            right: 12,
            child: FloatingActionButton.small(
              heroTag: 'pick-here',
              onPressed: _locating ? null : _useCurrentLocation,
              child: _locating
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
            ),
          ),
          // Layer 4: bottom card with coords + label + Confirm
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.fromLTRB(16, 14, 16, 14),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.place_outlined,
                            size: 18, color: scheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          '${_current.lat.toStringAsFixed(5)},  ${_current.lng.toStringAsFixed(5)}',
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _labelCtl,
                      decoration: const InputDecoration(
                        labelText: 'Label',
                        hintText: 'e.g. Home, Office, Mum\'s house',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _confirm(),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      onPressed: _confirm,
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Confirm location'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

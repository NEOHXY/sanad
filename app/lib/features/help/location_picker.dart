import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../l10n/strings.dart';
import '../../ui/map.dart';
import '../../ui/theme.dart';
import '../../ui/widgets.dart';

/// Move the map under the pin, then confirm. Returns the chosen point.
class LocationPicker extends StatefulWidget {
  final LatLng start;
  const LocationPicker({super.key, required this.start});

  static Future<LatLng?> pick(BuildContext context, LatLng start) =>
      Navigator.push<LatLng>(context, MaterialPageRoute(builder: (_) => LocationPicker(start: start)));

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _map = MapController();
  late LatLng _point = widget.start;

  Future<void> _gps() async {
    final pos = await StoreScope.read(context).currentPosition();
    if (!mounted) return;
    if (pos == null) {
      toast(context, t('Location is off. Move the map instead.'));
      return;
    }
    _map.move(LatLng(pos.$1, pos.$2), 17);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('Set the place'))),
    body: Stack(
      children: [
        BaseMap(center: widget.start, zoom: 16, controller: _map, onMove: (camera, _) => _point = camera.center),
        // The pin sits in the middle; its tip marks the point.
        const IgnorePointer(
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 40),
              child: Icon(Icons.location_on_rounded, size: 48, color: K.red),
            ),
          ),
        ),
        PositionedDirectional(
          end: 16,
          bottom: 104,
          child: FloatingActionButton.small(
            heroTag: 'gps',
            backgroundColor: Colors.white,
            foregroundColor: K.accent,
            onPressed: _gps,
            child: const Icon(Icons.my_location_rounded),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: FilledButton(onPressed: () => Navigator.pop(context, _point), child: Text(t('Use this place'))),
        ),
      ],
    ),
  );
}

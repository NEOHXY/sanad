import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'theme.dart';

/// OpenStreetMap base map. Tiles need a connection; with no signal the map is
/// blank but the markers still show. TODO: cache tiles for the demo area.
class BaseMap extends StatelessWidget {
  final LatLng center;
  final double zoom;
  final List<Widget> layers;
  final MapController? controller;
  final bool interactive;
  final void Function(MapCamera camera, bool hasGesture)? onMove;

  /// When given (two or more points), the map opens zoomed to show them all.
  final List<LatLng>? fitTo;

  /// Room to keep clear around [fitTo], for chips and sheets over the map.
  final EdgeInsets fitPadding;

  const BaseMap({
    super.key,
    required this.center,
    this.zoom = 14,
    this.layers = const [],
    this.controller,
    this.interactive = true,
    this.onMove,
    this.fitTo,
    this.fitPadding = const EdgeInsets.fromLTRB(48, 48, 48, 220),
  });

  @override
  Widget build(BuildContext context) => FlutterMap(
    mapController: controller,
    options: MapOptions(
      initialCenter: center,
      initialZoom: zoom,
      initialCameraFit: (fitTo?.length ?? 0) > 1 ? CameraFit.coordinates(coordinates: fitTo!, padding: fitPadding, maxZoom: 16) : null,
      minZoom: 4,
      maxZoom: 18,
      backgroundColor: const Color(0xFFE8ECEF),
      onPositionChanged: onMove,
      interactionOptions: InteractionOptions(flags: interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none),
    ),
    children: [
      TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'my.sanad.app'),
      ...layers,
      SimpleAttributionLayer.singleLink(text: '© OpenStreetMap contributors'),
    ],
  );
}

/// A round map pin with an icon.
class Pin extends StatelessWidget {
  final Color color;
  final IconData icon;
  final bool ring;

  /// White pin with a coloured edge and icon, for helpers, so they never
  /// look like a need.
  final bool outlined;
  const Pin({super.key, required this.color, required this.icon, this.ring = false, this.outlined = false});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: outlined ? Colors.white : color,
      shape: BoxShape.circle,
      border: Border.all(color: outlined ? color : Colors.white, width: ring ? 3 : 2),
      boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2))],
    ),
    child: Icon(icon, size: 16, color: outlined ? color : Colors.white),
  );
}

/// The "you are here" dot.
const meDot = DecoratedBox(
  decoration: BoxDecoration(
    color: K.blue,
    shape: BoxShape.circle,
    border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 3)),
    boxShadow: [BoxShadow(color: Color(0x551D56C4), blurRadius: 10)],
  ),
);

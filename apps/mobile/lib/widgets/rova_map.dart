import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import '../config/app_config.dart';
import '../models/rova_models.dart';
import '../theme/rova_theme.dart';

class RovaMap extends StatefulWidget {
  const RovaMap({
    super.key,
    required this.places,
    required this.selectedPlaceId,
    required this.route,
    required this.showUserLocation,
    required this.userLng,
    required this.userLat,
    required this.onPlaceTap,
  });

  final List<RovaPlace> places;
  final String? selectedPlaceId;
  final RouteResult? route;
  final bool showUserLocation;
  final double? userLng;
  final double? userLat;
  final ValueChanged<String> onPlaceTap;

  @override
  State<RovaMap> createState() => _RovaMapState();
}


bool _withinCampus(RovaPlace place) {
  if (place.lng == null || place.lat == null) return true;
  return place.lng! > 8.3 && place.lng! < 8.7 &&
      place.lat! > 8.2 && place.lat! < 8.9;
}

class _RovaMapState extends State<RovaMap> {
  MapboxMap? _map;
  CircleAnnotationManager? _manager;
  bool _styleReady = false;
  String? _lastRouteSignature;

  @override
  void didUpdateWidget(covariant RovaMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_manager != null) {
      _syncMarkers();
    }
    if (_styleReady) {
      _syncRoute();
    }
    if (widget.showUserLocation != oldWidget.showUserLocation) {
      _updateLocationComponent();
    }
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    _map = mapboxMap;
    await mapboxMap.setCamera(
      CameraOptions(
        center: Point(
          coordinates: Position(
            AppConfig.campusCenterLng,
            AppConfig.campusCenterLat,
          ),
        ),
        zoom: AppConfig.campusZoom,
        pitch: 0,
        bearing: 0,
      ),
    );
    _manager = await mapboxMap.annotations.createCircleAnnotationManager();
    _manager!.tapEvents(
      onTap: (annotation) {
        final data = annotation.customData;
        final placeId = data?['placeId'] as String?;
        if (placeId != null) widget.onPlaceTap(placeId);
      },
    );
    await _updateLocationComponent();
    _syncMarkers();
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData data) async {
    _styleReady = true;
    await _syncRoute();
  }

  Future<void> _updateLocationComponent() async {
    final map = _map;
    if (map == null) return;
    await map.location.updateSettings(
      LocationComponentSettings(
        enabled: widget.showUserLocation,
        pulsingEnabled: false,
        showAccuracyRing: false,
        puckBearingEnabled: false,
      ),
    );
    if (widget.showUserLocation &&
        widget.userLng != null &&
        widget.userLat != null) {
      await map.flyTo(
        CameraOptions(
          center: Point(
            coordinates: Position(widget.userLng!, widget.userLat!),
          ),
          zoom: 16,
        ),
        MapAnimationOptions(duration: 900),
      );
    }
  }

  Future<void> _syncMarkers() async {
    final manager = _manager;
    if (manager == null) return;
    await manager.deleteAll();
    final options = widget.places
        .where((place) => place.lng != null && place.lat != null)
        .where((place) => _withinCampus(place))
        .map(
          (place) => CircleAnnotationOptions(
            geometry: Point(
              coordinates: Position(place.lng!, place.lat!),
            ),
            circleColor: place.color,
            circleRadius: place.id == widget.selectedPlaceId ? 11 : 7,
            circleStrokeColor: Colors.white.toARGB32(),
            circleStrokeWidth: 2,
            customData: {'placeId': place.id},
          ),
        )
        .toList();
    if (options.isNotEmpty) {
      await manager.createMulti(options);
    }
  }

  Future<void> _syncRoute() async {
    final map = _map;
    if (map == null || !_styleReady) return;
    final signature = widget.route == null
        ? null
        : widget.route!.coordinates.map((c) => c.join(',')).join('|');
    if (signature == _lastRouteSignature) return;
    _lastRouteSignature = signature;

    try {
      await map.style.removeStyleLayer('rova-route-layer');
    } catch (_) {}
    try {
      await map.style.removeStyleSource('rova-route');
    } catch (_) {}

    if (widget.route == null || widget.route!.coordinates.length < 2) return;
    final geoJson = jsonEncode({
      'type': 'Feature',
      'geometry': {
        'type': 'LineString',
        'coordinates': widget.route!.coordinates,
      },
      'properties': {'name': 'ROVA route'},
    });
    await map.style.addSource(GeoJsonSource(id: 'rova-route', data: geoJson));
    await map.style.addLayer(
      LineLayer(
        id: 'rova-route-layer',
        sourceId: 'rova-route',
        lineColor: RovaColors.blue.toARGB32(),
        lineWidth: 5,
        lineOpacity: 0.92,
        lineCap: LineCap.ROUND,
        lineJoin: LineJoin.ROUND,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.hasMapbox) {
      return _MapPlaceholder(places: widget.places);
    }
    return MapWidget(
      key: const ValueKey('rova-map'),
      styleUri: AppConfig.mapboxStyleUrl,
      viewport: CameraViewportState(
        center: Point(
          coordinates: Position(
            AppConfig.campusCenterLng,
            AppConfig.campusCenterLat,
          ),
        ),
        zoom: AppConfig.campusZoom,
      ),
      onMapCreated: _onMapCreated,
      onStyleLoadedListener: _onStyleLoaded,
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({required this.places});

  final List<RovaPlace> places;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: RovaColors.canvas,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/brand/logo.png', width: 72, height: 72),
          const SizedBox(height: 16),
          Text(
            'Live campus map needs a Mapbox token',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Run with --dart-define=MAPBOX_ACCESS_TOKEN=... to load the University of Ilorin map and routes.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            '${places.length} verified campus places loaded from ROVA.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

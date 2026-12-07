import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class AppConfig {
  const AppConfig._();

  static const String mapboxToken = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');
  static const String mapboxStyleUrl = String.fromEnvironment(
    'MAPBOX_STYLE_URL',
    defaultValue: MapboxStyles.STANDARD,
  );
  static const String rovaGeoJsonUrl = String.fromEnvironment('ROVA_GEOJSON_URL');
  static const String googlePlacesKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://uvsgwevcvjpcyfniemkk.supabase.co',
  );
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_N7vVZ2mZesWGic4uPSj9SQ_DkLRFU3U',
  );
  static const String apiBaseUrl = String.fromEnvironment('ROVA_API_BASE_URL');
  static const double campusCenterLng = 8.4795;
  static const double campusCenterLat = 8.4961;
  static const double campusZoom = 15.2;

  static bool get hasMapbox => mapboxToken.isNotEmpty;
  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;
  static bool get hasGooglePlaces => googlePlacesKey.isNotEmpty;
  static bool get hasRovaApi => apiBaseUrl.isNotEmpty;
}

/// Global Map and Geospatial Configuration for ORBIT Partner App.
/// Supports switching between public and self-hosted OpenStreetMap / OSRM / Nominatim infrastructure.
class MapConfig {
  MapConfig._();

  /// Dark matter / sleek mobility tile provider (Uber-style)
  static const String darkTileUrl =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png';

  /// Clean light voyager tile provider
  static const String lightTileUrl =
      'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';

  /// Standard OpenStreetMap tile provider
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Active tile URL template
  static String activeTileUrl({bool isDark = true}) =>
      isDark ? darkTileUrl : lightTileUrl;

  /// Open Source Routing Machine (OSRM) endpoint
  static const String osrmBaseUrl = 'https://router.project-osrm.org';

  /// Nominatim Geocoding & Reverse Search endpoint
  static const String nominatimBaseUrl = 'https://nominatim.openstreetmap.org';

  /// Default subdomains for Carto / OSM tile clusters
  static const List<String> subdomains = ['a', 'b', 'c', 'd'];

  /// GPS Configuration
  static const int locationUpdateIntervalSeconds = 3;
  static const int locationDistanceFilterMeters = 5;
  static const double defaultZoom = 15.5;

  /// Fallback coordinate (Default city center if GPS unavailable)
  static const double defaultLat = 18.5596;
  static const double defaultLng = 73.7857;
}

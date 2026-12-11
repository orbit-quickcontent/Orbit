/// Global MapLibre GL and Geospatial Configuration for ORBIT Partner App.
/// Supports OpenFreeMap / Carto vector styles alongside OSRM / Nominatim endpoints.
class MapConfig {
  MapConfig._();

  /// MapLibre Style Spec v8 dark vector style (matches Orbit Midnight Ink palette)
  static const String mapLibreDarkStyle =
      'https://tiles.openfreemap.org/styles/dark';

  /// MapLibre Style Spec v8 light vector style (shared with Client App)
  static const String mapLibreLightStyle =
      'https://tiles.openfreemap.org/styles/liberty';

  /// MapLibre fallback globe / demo style
  static const String mapLibreDemoStyle =
      'https://demotiles.maplibre.org/globe.json';

  /// Active MapLibre GL style URL
  static String activeStyleUrl({bool isDark = true}) =>
      isDark ? mapLibreDarkStyle : mapLibreLightStyle;

  /// Legacy raster fallback URLs (retained for reference)
  static const String darkTileUrl =
      'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png';
  static const String lightTileUrl =
      'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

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

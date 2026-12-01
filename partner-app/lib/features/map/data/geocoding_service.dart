import 'dart:async';
import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/config/map_config.dart';

class GeocodingResult {
  final String displayName;
  final String shortAddress;
  final LatLng location;

  const GeocodingResult({
    required this.displayName,
    required this.shortAddress,
    required this.location,
  });
}

class GeocodingService {
  final Dio _dio;
  final Map<String, List<GeocodingResult>> _searchCache = {};
  final Map<String, String> _reverseCache = {};
  Timer? _debounceTimer;

  GeocodingService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: MapConfig.nominatimBaseUrl,
                headers: {
                  'User-Agent': 'OrbitPartnerApp/2.0 (contact@orbit.app)',
                },
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 6),
              ),
            );

  /// Search location with debounce and cache
  Future<List<GeocodingResult>> search(String query, {int debounceMs = 400}) {
    final completer = Completer<List<GeocodingResult>>();
    _debounceTimer?.cancel();

    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return Future.value([]);

    if (_searchCache.containsKey(cleanQuery)) {
      return Future.value(_searchCache[cleanQuery]!);
    }

    _debounceTimer = Timer(Duration(milliseconds: debounceMs), () async {
      try {
        final response = await _dio.get(
          '/search',
          queryParameters: {
            'q': cleanQuery,
            'format': 'json',
            'limit': 5,
            'addressdetails': 1,
          },
        );

        final list = response.data;
        final results = <GeocodingResult>[];

        if (list is List) {
          for (final item in list) {
            final lat = double.tryParse(item['lat']?.toString() ?? '');
            final lon = double.tryParse(item['lon']?.toString() ?? '');
            final displayName = item['display_name']?.toString() ?? '';

            if (lat != null && lon != null) {
              final parts = displayName.split(',');
              final short = parts.length > 2
                  ? '${parts[0].trim()}, ${parts[1].trim()}'
                  : displayName;

              results.add(
                GeocodingResult(
                  displayName: displayName,
                  shortAddress: short,
                  location: LatLng(lat, lon),
                ),
              );
            }
          }
        }

        _searchCache[cleanQuery] = results;
        completer.complete(results);
      } catch (_) {
        completer.complete([]);
      }
    });

    return completer.future;
  }

  /// Reverse geocode coordinates to human readable address
  Future<String> reverseGeocode(LatLng location) async {
    final key = '${location.latitude.toStringAsFixed(4)},${location.longitude.toStringAsFixed(4)}';
    if (_reverseCache.containsKey(key)) {
      return _reverseCache[key]!;
    }

    try {
      final response = await _dio.get(
        '/reverse',
        queryParameters: {
          'lat': location.latitude,
          'lon': location.longitude,
          'format': 'json',
          'zoom': 18,
          'addressdetails': 1,
        },
      );

      final data = response.data;
      final displayName = data?['display_name']?.toString() ?? 'Pune, Maharashtra';
      final parts = displayName.split(',');
      final shortAddress = parts.length > 2
          ? '${parts[0].trim()}, ${parts[1].trim()}'
          : displayName;

      _reverseCache[key] = shortAddress;
      return shortAddress;
    } catch (_) {
      return 'Current Location';
    }
  }

  void dispose() {
    _debounceTimer?.cancel();
  }
}

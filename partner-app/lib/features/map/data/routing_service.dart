import 'package:dio/dio.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/config/map_config.dart';

class RouteResult {
  final List<LatLng> points;
  final double distanceMeters;
  final double durationSeconds;
  final String formattedDistance;
  final String formattedDuration;
  final String formattedArrivalTime;
  final String nextInstruction;
  final String nextStepDistance;

  const RouteResult({
    required this.points,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.formattedDistance,
    required this.formattedDuration,
    required this.formattedArrivalTime,
    this.nextInstruction = 'Head toward shoot location',
    this.nextStepDistance = '',
  });

  double get distanceKm => distanceMeters / 1000.0;
  int get durationMinutes => (durationSeconds / 60.0).ceil();
}

class RoutingService {
  final Dio _dio;

  RoutingService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: MapConfig.osrmBaseUrl,
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
              ),
            );

  /// Computes geodesic distance in meters between two coordinates.
  static double distanceMetersBetween(LatLng origin, LatLng destination) {
    return const Distance().as(LengthUnit.Meter, origin, destination);
  }

  /// Estimates city ETA in minutes (~28 km/h average urban speed).
  static int estimateEtaMinutes(double distanceMeters) {
    final km = distanceMeters / 1000.0;
    return ((km / 28.0) * 60.0).ceil().clamp(2, 120);
  }

  /// Calculates driving route between origin and destination via OSRM.
  Future<RouteResult> getRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    try {
      final url =
          '/route/v1/driving/${origin.longitude},${origin.latitude};${destination.longitude},${destination.latitude}?overview=full&geometries=geojson&steps=true';

      final response = await _dio.get(url);
      final data = response.data;

      if (data != null &&
          data['code'] == 'Ok' &&
          (data['routes'] as List?)?.isNotEmpty == true) {
        final route = data['routes'][0];
        final distanceMeters = (route['distance'] as num?)?.toDouble() ?? 0.0;
        final durationSeconds = (route['duration'] as num?)?.toDouble() ?? 0.0;

        final geometry = route['geometry'] as Map<String, dynamic>?;
        final coordinates = (geometry?['coordinates'] as List?) ?? [];

        final points = <LatLng>[];
        for (final coord in coordinates) {
          if (coord is List && coord.length >= 2) {
            final lng = (coord[0] as num).toDouble();
            final lat = (coord[1] as num).toDouble();
            points.add(LatLng(lat, lng));
          }
        }

        if (points.isEmpty) {
          points.add(origin);
          points.add(destination);
        }

        final stepInfo = _extractFirstStep(route['legs'] as List?);

        return RouteResult(
          points: points,
          distanceMeters: distanceMeters,
          durationSeconds: durationSeconds,
          formattedDistance: _formatDistance(distanceMeters),
          formattedDuration: _formatDuration(durationSeconds),
          formattedArrivalTime: _formatArrivalTime(durationSeconds),
          nextInstruction: stepInfo.$1,
          nextStepDistance: stepInfo.$2,
        );
      }
    } catch (_) {}

    // Fallback: Generate direct bearing waypoint interpolation
    return _generateFallbackRoute(origin, destination);
  }

  (String, String) _extractFirstStep(List? legs) {
    if (legs == null || legs.isEmpty) {
      return ('Follow route to shoot location', '');
    }
    final firstLeg = legs.first as Map?;
    final steps = firstLeg?['steps'] as List?;
    if (steps == null || steps.isEmpty) {
      return ('Follow route to shoot location', '');
    }
    // Prefer the first turn/maneuver step when leg starts with depart + immediate turn
    final targetStep = (steps.length > 1 ? steps[1] : steps[0]) as Map?;
    final maneuver = targetStep?['maneuver'] as Map?;
    final type = maneuver?['type']?.toString() ?? 'continue';
    final modifier = maneuver?['modifier']?.toString() ?? '';
    final streetName = targetStep?['name']?.toString() ?? '';
    final dist = (targetStep?['distance'] as num?)?.toDouble() ?? 0.0;

    final actionLabel = _humanizeManeuver(type, modifier, streetName);
    final distLabel = dist > 0 ? _formatDistance(dist) : '';
    return (actionLabel, distLabel);
  }

  String _humanizeManeuver(String type, String modifier, String streetName) {
    final dir = modifier.isNotEmpty ? ' ${modifier.replaceAll('_', ' ')}' : '';
    final action = switch (type) {
      'turn' => 'Turn$dir',
      'depart' => 'Head$dir',
      'arrive' => 'Arrive at shoot location',
      'roundabout' || 'rotary' => 'Take roundabout',
      'merge' => 'Merge$dir',
      'fork' => 'Keep$dir',
      _ => 'Continue$dir',
    };
    if (streetName.trim().isNotEmpty && type != 'arrive') {
      return '$action onto ${streetName.trim()}';
    }
    return action;
  }

  RouteResult _generateFallbackRoute(LatLng origin, LatLng destination) {
    final distance = distanceMetersBetween(origin, destination);
    final durationSeconds = (distance / 8.33).clamp(60.0, 7200.0); // ~30 km/h city speed

    return RouteResult(
      points: [origin, destination],
      distanceMeters: distance,
      durationSeconds: durationSeconds,
      formattedDistance: _formatDistance(distance),
      formattedDuration: _formatDuration(durationSeconds),
      formattedArrivalTime: _formatArrivalTime(durationSeconds),
      nextInstruction: 'Head directly toward shoot spot',
      nextStepDistance: _formatDistance(distance),
    );
  }

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    final km = meters / 1000.0;
    return '${km.toStringAsFixed(1)} km';
  }

  String _formatDuration(double seconds) {
    final minutes = (seconds / 60.0).ceil();
    if (minutes < 60) {
      return '$minutes min';
    }
    final hours = minutes ~/ 60;
    final remainingMin = minutes % 60;
    return remainingMin > 0 ? '$hours hr $remainingMin min' : '$hours hr';
  }

  String _formatArrivalTime(double durationSeconds) {
    final arrival = DateTime.now().add(Duration(seconds: durationSeconds.round()));
    final hour = arrival.hour > 12 ? arrival.hour - 12 : (arrival.hour == 0 ? 12 : arrival.hour);
    final minute = arrival.minute.toString().padLeft(2, '0');
    final period = arrival.hour >= 12 ? 'pm' : 'am';
    return '$hour:$minute$period';
  }
}

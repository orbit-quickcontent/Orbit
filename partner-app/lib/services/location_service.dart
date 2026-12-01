import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../core/api_client.dart';
import '../core/config/map_config.dart';

class PartnerLocation {
  final LatLng position;
  final double accuracy;
  final double speed;
  final double heading;
  final DateTime timestamp;

  const PartnerLocation({
    required this.position,
    required this.accuracy,
    required this.speed,
    required this.heading,
    required this.timestamp,
  });

  double get latitude => position.latitude;
  double get longitude => position.longitude;
}

class LocationService {
  static final LocationService _instance = LocationService._internal();
  factory LocationService() => _instance;
  LocationService._internal();

  StreamSubscription<Position>? _positionSubscription;
  final _locationController = StreamController<PartnerLocation>.broadcast();
  Stream<PartnerLocation> get onLocationChanged => _locationController.stream;

  PartnerLocation? _lastKnownLocation;
  PartnerLocation? get lastKnownLocation => _lastKnownLocation;

  bool _isTracking = false;
  bool get isTracking => _isTracking;

  double _lastValidHeading = 0.0;

  /// Check and request GPS permissions
  Future<bool> checkPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Get immediate current location or cached fallback
  Future<PartnerLocation> getCurrentLocation() async {
    try {
      final hasPermission = await checkPermission();
      if (hasPermission) {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 5),
        );
        final loc = _mapPositionToPartnerLocation(pos);
        _lastKnownLocation = loc;
        return loc;
      }
    } catch (_) {}

    final fallback = PartnerLocation(
      position: const LatLng(MapConfig.defaultLat, MapConfig.defaultLng),
      accuracy: 10.0,
      speed: 0.0,
      heading: _lastValidHeading,
      timestamp: DateTime.now(),
    );
    _lastKnownLocation ??= fallback;
    return _lastKnownLocation!;
  }

  /// Start continuous GPS tracking
  Future<void> startTracking({bool sendToBackend = true}) async {
    if (_isTracking) return;
    final hasPermission = await checkPermission();
    if (!hasPermission) return;

    _isTracking = true;

    final locationSettings = AndroidSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: MapConfig.locationDistanceFilterMeters,
      intervalDuration: const Duration(seconds: MapConfig.locationUpdateIntervalSeconds),
      foregroundNotificationConfig: const ForegroundNotificationConfig(
        notificationText: 'ORBIT Partner is active and tracking your location for shoots',
        notificationTitle: 'ORBIT Partner Active',
        enableWakeLock: true,
      ),
    );

    _positionSubscription = Geolocator.getPositionStream(
      locationSettings: defaultTargetPlatform == TargetPlatform.android
          ? locationSettings
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 5,
            ),
    ).listen((Position pos) {
      final loc = _mapPositionToPartnerLocation(pos);
      _lastKnownLocation = loc;
      _locationController.add(loc);

      if (sendToBackend) {
        _syncLocationToBackend(loc);
      }
    }, onError: (err) {
      debugPrint('GPS stream error: $err');
    });
  }

  void stopTracking() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _isTracking = false;
  }

  PartnerLocation _mapPositionToPartnerLocation(Position pos) {
    // Smooth heading
    if (pos.heading > 0) {
      _lastValidHeading = pos.heading;
    }

    return PartnerLocation(
      position: LatLng(pos.latitude, pos.longitude),
      accuracy: pos.accuracy,
      speed: pos.speed,
      heading: _lastValidHeading,
      timestamp: pos.timestamp,
    );
  }

  Future<void> _syncLocationToBackend(PartnerLocation loc) async {
    try {
      await partnerApiClient.post(
        '/location/update',
        data: {
          'latitude': loc.latitude,
          'longitude': loc.longitude,
          'heading': loc.heading,
          'speed': loc.speed,
          'accuracy': loc.accuracy,
          'timestamp': loc.timestamp.toIso8601String(),
        },
      );
    } catch (_) {}
  }
}

final partnerLocationService = LocationService();

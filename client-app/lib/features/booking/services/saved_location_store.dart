import 'package:shared_preferences/shared_preferences.dart';

/// Immutable snapshot of the client's last known or manually edited shoot location.
class SavedLocationData {
  final String? address;
  final double? latitude;
  final double? longitude;
  final bool isCustom;

  const SavedLocationData({
    this.address,
    this.latitude,
    this.longitude,
    this.isCustom = false,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get hasAddress => address != null && address!.trim().isNotEmpty;
}

/// Shared persistence helper for the client's active shoot address & coordinates.
///
/// Prevents background GPS detection from overwriting a manually edited or
/// map-selected venue address while keeping Home, Packages, LocationPicker,
/// and BookingReview in sync.
class SavedLocationStore {
  SavedLocationStore._();

  static const String _keyLabel = 'orbit_last_location_label';
  static const String _keyLat = 'orbit_last_location_lat';
  static const String _keyLng = 'orbit_last_location_lng';
  static const String _keyCustom = 'orbit_location_is_custom';

  static Future<SavedLocationData> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final label = prefs.getString(_keyLabel)?.trim();
      final lat = prefs.getDouble(_keyLat);
      final lng = prefs.getDouble(_keyLng);
      final isCustom = prefs.getBool(_keyCustom) ?? false;
      return SavedLocationData(
        address: (label != null && label.isNotEmpty) ? label : null,
        latitude: lat,
        longitude: lng,
        isCustom: isCustom,
      );
    } catch (_) {
      return const SavedLocationData();
    }
  }

  static Future<void> save({
    required String address,
    double? latitude,
    double? longitude,
    bool isCustom = true,
  }) async {
    final trimmed = address.trim();
    if (trimmed.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyLabel, trimmed);
      await prefs.setBool(_keyCustom, isCustom);
      if (latitude != null && longitude != null) {
        await prefs.setDouble(_keyLat, latitude);
        await prefs.setDouble(_keyLng, longitude);
      }
    } catch (_) {}
  }

  /// Stores a GPS-detected location only when the user has not locked in a custom one.
  static Future<bool> saveDetectedIfNotCustom({
    required String address,
    double? latitude,
    double? longitude,
  }) async {
    final existing = await load();
    if (existing.isCustom) return false;
    await save(
      address: address,
      latitude: latitude,
      longitude: longitude,
      isCustom: false,
    );
    return true;
  }
}

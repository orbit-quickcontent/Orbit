import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';

class LocationPickerScreen extends StatefulWidget {
  final String packageId;
  @visibleForTesting
  final Widget? previewMapBackdrop;

  const LocationPickerScreen({
    super.key,
    required this.packageId,
    this.previewMapBackdrop,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  MapLibreMapController? _mapController;
  LatLng _selectedLocation = const LatLng(20.5937, 78.9629);
  bool _hasLocation = false;
  String _address = '';
  bool _isLocating = true;
  Symbol? _marker;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }

      Position? position = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: true,
      );

      position ??= await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5),
        forceAndroidLocationManager: true,
      );

      if (!mounted) return;
      setState(() {
        _selectedLocation = LatLng(position!.latitude, position.longitude);
        _hasLocation = true;
        _isLocating = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_selectedLocation, 15),
      );
      await _updateMarker(_selectedLocation);
      await _reverseGeocode(_selectedLocation);
    } catch (_) {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _updateMarker(LatLng position) async {
    if (_mapController == null) return;
    if (_marker != null) {
      await _mapController!.removeSymbol(_marker!);
    }
    _marker = await _mapController!.addSymbol(SymbolOptions(
      geometry: position,
      iconImage: 'marker',
      iconSize: 1.5,
      iconColor: '#FF7100',
    ));
  }

  Future<void> _reverseGeocode(LatLng position) async {
    try {
      final nominatimRes = await http.get(
        Uri.parse('https://nominatim.openstreetmap.org/reverse?lat=${position.latitude}&lon=${position.longitude}&format=json'),
        headers: {'User-Agent': 'ORBIT-App/1.0'},
      );
      if (nominatimRes.statusCode == 200 && mounted) {
        final data = jsonDecode(nominatimRes.body);
        setState(() => _address = data['display_name'] ?? '');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _address = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}');
      }
    }
  }

  void _onMapClick(math.Point<double> point, LatLng coordinates) async {
    setState(() {
      _selectedLocation = coordinates;
      _hasLocation = true;
      _address = 'Updating address...';
    });
    await _updateMarker(coordinates);
    await _reverseGeocode(coordinates);
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          children: [
            if (widget.previewMapBackdrop != null)
              SizedBox.expand(child: widget.previewMapBackdrop!)
            else
              MapLibreMap(
                key: ValueKey('loc_map_${palette.isDark}'),
                styleString: palette.isDark
                    ? 'https://tiles.openfreemap.org/styles/dark'
                    : 'https://tiles.openfreemap.org/styles/liberty',
                initialCameraPosition: CameraPosition(target: _selectedLocation, zoom: 14),
                onMapCreated: (controller) {
                  _mapController = controller;
                  if (!_isLocating) {
                    _updateMarker(_selectedLocation);
                  }
                },
                onMapClick: _onMapClick,
                myLocationEnabled: true,
                myLocationTrackingMode: MyLocationTrackingMode.none,
              ),

            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.sidePadding,
                  vertical: OrbitSpacing.space12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: OrbitSpacing.minTouchTarget,
                      height: OrbitSpacing.minTouchTarget,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.surface,
                        border: palette.cardBorder != null
                            ? Border.all(color: palette.cardBorder!, width: 1)
                            : null,
                        boxShadow: palette.cardShadow,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => context.pop(),
                          child: Icon(LucideIcons.arrowLeft, size: 20, color: palette.textPrimary),
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.space12),
                    Expanded(
                      child: Container(
                        height: OrbitSpacing.minTouchTarget,
                        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space16),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: OrbitRadius.pill,
                          border: palette.cardBorder != null
                              ? Border.all(color: palette.cardBorder!, width: 1)
                              : null,
                          boxShadow: palette.cardShadow,
                        ),
                        child: Row(
                          children: [
                            Icon(LucideIcons.search, size: 18, color: palette.textSecondary),
                            const SizedBox(width: OrbitSpacing.space8),
                            Expanded(
                              child: Text(
                                'Tap on map to pick shoot spot',
                                style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  OrbitSpacing.sidePadding,
                  OrbitSpacing.space20,
                  OrbitSpacing.sidePadding,
                  MediaQuery.paddingOf(context).bottom + OrbitSpacing.space20,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(OrbitRadius.r20)),
                  border: palette.isDark
                      ? Border(top: BorderSide(color: palette.borderSubtle, width: 1))
                      : null,
                  boxShadow: palette.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.accent,
                          ),
                          child: Icon(LucideIcons.mapPin, color: palette.onAccent, size: 18),
                        ),
                        const SizedBox(width: OrbitSpacing.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selected location',
                                style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _address.isEmpty ? 'Tap the map to set location' : _address,
                                style: OrbitTypography.body.copyWith(color: palette.textPrimary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.space16),
                    Row(
                      children: [
                        Expanded(
                          child: OrbitSecondaryButton(
                            label: 'Locate me',
                            icon: LucideIcons.locateFixed,
                            height: OrbitSpacing.minTouchTarget,
                            onPressed: _getCurrentLocation,
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.space12),
                        Expanded(
                          child: OrbitPrimaryButton(
                            label: 'Proceed',
                            height: OrbitSpacing.minTouchTarget,
                            onPressed: _hasLocation
                                ? () {
                                    OrbitMotion.lightTap();
                                    final confirmedAddress = _address.isNotEmpty &&
                                            !_address.startsWith('Updating')
                                        ? _address
                                        : '${_selectedLocation.latitude.toStringAsFixed(4)}, ${_selectedLocation.longitude.toStringAsFixed(4)}';
                                    context.push('/review', extra: {
                                      'packageId': widget.packageId,
                                      'latitude': _selectedLocation.latitude,
                                      'longitude': _selectedLocation.longitude,
                                      'address': confirmedAddress,
                                    });
                                  }
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

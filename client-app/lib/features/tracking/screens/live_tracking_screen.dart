import 'dart:async';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';

class LiveTrackingScreen extends StatefulWidget {
  final String bookingId;
  @visibleForTesting
  final Widget? previewMapBackdrop;

  const LiveTrackingScreen({
    super.key,
    required this.bookingId,
    this.previewMapBackdrop,
  });

  @override
  State<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends State<LiveTrackingScreen> {
  MapLibreMapController? _mapController;
  Timer? _locationPollTimer;
  LatLng? _partnerLocation;
  LatLng? _clientLocation;
  double? _etaMinutes;
  Symbol? _partnerMarker;
  Symbol? _clientMarker;
  Line? _routeLine;
  bool _styleLoaded = false;
  bool _imagesRegistered = false;
  bool _pollInFlight = false;
  String _partnerName = 'Your Creator';

  @override
  void initState() {
    super.initState();
    _loadBooking();
    _startLocationPolling();
  }

  @override
  void dispose() {
    _locationPollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBooking() async {
    try {
      final res = await apiClient.get('/bookings/${widget.bookingId}');
      final booking = res.data;
      if (!mounted) return;
      final rawName = booking['partner']?['user']?['name']?.toString() ??
          booking['partner']?['displayName']?.toString();
      setState(() {
        _clientLocation = LatLng(
          (booking['latitude'] as num?)?.toDouble() ?? 28.6,
          (booking['longitude'] as num?)?.toDouble() ?? 77.2,
        );
        _partnerName =
            OrbitFormat.capitalizeName(rawName, fallback: 'Your Creator');
      });
      if (_clientLocation != null) {
        await _updateClientMarker(_clientLocation!);
      }

      final partnerLat = booking['partner']?['latitude'];
      final partnerLng = booking['partner']?['longitude'];
      if (partnerLat != null && partnerLng != null) {
        final loc = LatLng(
            (partnerLat as num).toDouble(), (partnerLng as num).toDouble());
        setState(() => _partnerLocation = loc);
        await _updatePartnerMarker(loc);
        if (_clientLocation != null) {
          await _drawRoute(loc, _clientLocation!);
        }
      }
    } catch (_) {}
  }

  void _startLocationPolling() {
    _locationPollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (_pollInFlight) return;
      _pollInFlight = true;
      try {
        final res = await apiClient.get('/bookings/${widget.bookingId}');
        final booking = res.data;
        if (!mounted || booking == null) return;

        final partnerLat = booking['partner']?['latitude'];
        final partnerLng = booking['partner']?['longitude'];

        if (partnerLat != null && partnerLng != null) {
          final newLocation = LatLng(
              (partnerLat as num).toDouble(), (partnerLng as num).toDouble());
          final rawName = booking['partner']?['displayName']?.toString();
          final moved = _partnerLocation == null ||
              (newLocation.latitude - _partnerLocation!.latitude).abs() >
                  0.00003 ||
              (newLocation.longitude - _partnerLocation!.longitude).abs() >
                  0.00003;
          if (!moved && rawName == _partnerName) return;
          setState(() {
            _partnerLocation = newLocation;
            if (rawName != null && rawName.trim().isNotEmpty) {
              _partnerName =
                  OrbitFormat.capitalizeName(rawName, fallback: _partnerName);
            }
          });
          if (moved) {
            await _updatePartnerMarker(newLocation);
            if (_clientLocation != null) {
              await _drawRoute(newLocation, _clientLocation!);
            }
          }
        }
      } catch (_) {
      } finally {
        _pollInFlight = false;
      }
    });
  }

  Future<void> _updatePartnerMarker(LatLng position) async {
    if (_mapController == null || !_styleLoaded) return;
    if (_partnerMarker != null) {
      await _mapController!.removeSymbol(_partnerMarker!);
    }
    _partnerMarker = await _mapController!.addSymbol(SymbolOptions(
      geometry: position,
      iconImage: 'orbit_creator_pin',
      iconSize: 0.78,
      textField: _partnerName,
      textColor: '#FCF5E3',
      textHaloColor: '#04061B',
      textHaloWidth: 1.8,
      textSize: 11,
      textOffset: const Offset(0, 1.5),
    ));
    _mapController!.animateCamera(CameraUpdate.newLatLng(position));
  }

  Future<void> _updateClientMarker(LatLng position) async {
    if (_mapController == null || !_styleLoaded) return;
    if (_clientMarker != null) {
      await _mapController!.removeSymbol(_clientMarker!);
    }
    _clientMarker = await _mapController!.addSymbol(SymbolOptions(
      geometry: position,
      iconImage: 'orbit_client_pin',
      iconSize: 0.75,
    ));
  }

  Future<void> _registerTrackingIcons(MapLibreMapController controller) async {
    if (_imagesRegistered) return;
    try {
      Future<Uint8List> drawDisc(Color fill, Color ring) async {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        canvas.drawCircle(const Offset(28, 28), 20, Paint()..color = fill);
        canvas.drawCircle(
          const Offset(28, 28),
          18,
          Paint()
            ..color = ring
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
        canvas.drawCircle(
            const Offset(28, 28), 6, Paint()..color = const Color(0xFFFCF5E3));
        final image = await recorder.endRecording().toImage(56, 56);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        return data!.buffer.asUint8List();
      }

      await Future.wait([
        controller.addImage('orbit_creator_pin',
            await drawDisc(const Color(0xFF04061B), const Color(0xFFFF7100))),
        controller.addImage('orbit_client_pin',
            await drawDisc(const Color(0xFFFF7100), const Color(0xFF04061B))),
      ]);
      _imagesRegistered = true;
    } catch (_) {}
  }

  Future<void> _drawRoute(LatLng origin, LatLng dest) async {
    try {
      dynamic routeData;
      try {
        final res = await apiClient.get('/maps/route', params: {
          'originLat': origin.latitude,
          'originLng': origin.longitude,
          'destLat': dest.latitude,
          'destLng': dest.longitude,
        });
        routeData = res.data;
      } catch (_) {
        final osrmRes = await Dio().get(
          'https://router.project-osrm.org/route/v1/driving/${origin.longitude},${origin.latitude};${dest.longitude},${dest.latitude}?overview=full&geometries=geojson',
        );
        final routes = osrmRes.data?['routes'] as List?;
        if (routes != null && routes.isNotEmpty) {
          routeData = {
            'geometry': routes.first['geometry'],
            'durationSeconds': routes.first['duration'],
          };
        }
      }

      if (routeData == null || !mounted) return;
      final durationSeconds =
          (routeData['durationSeconds'] as num?)?.toDouble();
      if (durationSeconds != null && durationSeconds > 0) {
        setState(
            () => _etaMinutes = (durationSeconds / 60.0).clamp(1.0, 120.0));
      }

      final geometry = routeData['geometry'];
      if (geometry != null && _mapController != null && _styleLoaded) {
        if (_routeLine != null) await _mapController!.removeLine(_routeLine!);
        final coords = (geometry['coordinates'] as List)
            .map((c) =>
                LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
            .toList();
        _routeLine = await _mapController!.addLine(LineOptions(
          geometry: coords,
          lineColor: '#FF7100',
          lineWidth: 4.0,
          lineOpacity: 0.95,
        ));
      }
    } catch (_) {}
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
                key: ValueKey('track_map_${palette.isDark}'),
                styleString: palette.isDark
                    ? 'https://tiles.openfreemap.org/styles/dark'
                    : 'https://tiles.openfreemap.org/styles/liberty',
                initialCameraPosition: CameraPosition(
                  target: _clientLocation ??
                      _partnerLocation ??
                      const LatLng(20.5937, 78.9629),
                  zoom: (_clientLocation != null || _partnerLocation != null)
                      ? 14
                      : 4.5,
                ),
                onMapCreated: (controller) {
                  _mapController = controller;
                },
                onStyleLoadedCallback: () async {
                  final controller = _mapController;
                  if (controller == null || !mounted) return;
                  _styleLoaded = true;
                  await _registerTrackingIcons(controller);
                  if (_clientLocation != null) {
                    await _updateClientMarker(_clientLocation!);
                  }
                  if (_partnerLocation != null) {
                    await _updatePartnerMarker(_partnerLocation!);
                    if (_clientLocation != null) {
                      await _drawRoute(_partnerLocation!, _clientLocation!);
                    }
                  }
                },
                myLocationEnabled: false,
              ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(OrbitSpacing.sidePadding),
                child: Container(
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
                      onTap: () => Navigator.pop(context),
                      child: Icon(LucideIcons.arrowLeft,
                          size: 20, color: palette.textPrimary),
                    ),
                  ),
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
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(OrbitRadius.r20)),
                  border: palette.isDark
                      ? Border(
                          top:
                              BorderSide(color: palette.borderSubtle, width: 1))
                      : null,
                  boxShadow: palette.cardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: palette.accent,
                      ),
                      child: Icon(LucideIcons.navigation,
                          color: palette.onAccent, size: 20),
                    ),
                    const SizedBox(width: OrbitSpacing.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _partnerName,
                            style: OrbitTypography.bodyBold
                                .copyWith(color: palette.textPrimary),
                          ),
                          Text(
                            _partnerLocation != null
                                ? (_etaMinutes != null
                                    ? 'ETA: ~${_etaMinutes!.round()} min'
                                    : 'Creator is on the way')
                                : 'Waiting for creator location...',
                            style: OrbitTypography.caption
                                .copyWith(color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (_etaMinutes != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.space12,
                          vertical: OrbitSpacing.space8,
                        ),
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: OrbitRadius.pill,
                        ),
                        child: Text(
                          '~${_etaMinutes!.round()} min',
                          style: OrbitTypography.captionBold
                              .copyWith(color: palette.onAccent),
                        ),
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

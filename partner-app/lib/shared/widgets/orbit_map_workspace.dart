import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import '../../core/config/map_config.dart';
import '../../core/theme/orbit_theme.dart';
import '../../features/map/data/routing_service.dart';
import '../../services/location_service.dart';

class DemandZone {
  final String name;
  final ll.LatLng center;
  final double multiplier;
  final double radiusMeters;
  final Color color;

  const DemandZone({
    required this.name,
    required this.center,
    required this.multiplier,
    required this.radiusMeters,
    required this.color,
  });
}

class OrbitMapWorkspace extends StatefulWidget {
  @visibleForTesting
  static Widget Function(BuildContext context, bool isDark, bool showRoute)?
      previewBackdropBuilder;

  final bool isOnline;
  final bool isNavigating;
  final bool? isDark;
  final bool showVenuePill;
  final String? activeBookingId;
  final ll.LatLng? destination;
  final String? destinationAddress;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onSearchPressed;
  final VoidCallback? onSafetyPressed;
  final VoidCallback? onRecenterPressed;
  final VoidCallback? onNearbyClientsPressed;
  final List<DemandZone>? demandZones;
  final List<Map<String, dynamic>>? clientPins;
  final void Function(Map<String, dynamic>)? onClientPinTap;
  final ValueChanged<RouteResult>? onRouteUpdated;
  final double controlsBottomOffset;

  const OrbitMapWorkspace({
    super.key,
    required this.isOnline,
    this.isNavigating = false,
    this.isDark,
    this.showVenuePill = false,
    this.activeBookingId,
    this.destination,
    this.destinationAddress,
    this.onMenuPressed,
    this.onSearchPressed,
    this.onSafetyPressed,
    this.onRecenterPressed,
    this.onNearbyClientsPressed,
    this.demandZones,
    this.clientPins,
    this.onClientPinTap,
    this.onRouteUpdated,
    this.controlsBottomOffset = 240.0,
  });

  @override
  State<OrbitMapWorkspace> createState() => _OrbitMapWorkspaceState();
}

class _OrbitMapWorkspaceState extends State<OrbitMapWorkspace>
    with SingleTickerProviderStateMixin {
  static const String _partnerPinId = 'orbit_partner_pin';
  static const String _clientPinId = 'orbit_client_pin';
  static const String _clientLivePinId = 'orbit_client_pin_live';
  static const String _destPinId = 'orbit_dest_pin';

  ml.MapLibreMapController? _mapController;
  final RoutingService _routingService = RoutingService();

  bool _styleLoaded = false;
  bool _hasLocationPermission = false;
  bool _imagesRegistered = false;
  bool _syncInFlight = false;
  bool _pendingSync = false;
  bool _markerUpdateInFlight = false;
  int _lastMarkerUpdateMs = 0;

  // Partner position & heading
  ll.LatLng _currentPosition =
      const ll.LatLng(MapConfig.defaultLat, MapConfig.defaultLng);
  ll.LatLng _targetPosition =
      const ll.LatLng(MapConfig.defaultLat, MapConfig.defaultLng);
  ll.LatLng _animStartPos =
      const ll.LatLng(MapConfig.defaultLat, MapConfig.defaultLng);
  double _currentHeading = 0.0;
  double _animStartHeading = 0.0;
  double _targetHeading = 0.0;

  // Active OSRM route
  RouteResult? _activeRoute;

  // Native MapLibre annotation handles
  ml.Symbol? _partnerSymbol;
  ml.Circle? _partnerPulseCircle;
  ml.Symbol? _destinationSymbol;
  final List<ml.Line> _routeLines = [];
  final List<ml.Circle> _demandCircles = [];
  final Map<String, Map<String, dynamic>> _pinDataBySymbolId = {};

  late final AnimationController _moveAnimController;
  StreamSubscription<PartnerLocation>? _locSub;

  final List<DemandZone> _defaultDemandZones = const [
    DemandZone(
      name: 'High Street Hub',
      center: ll.LatLng(18.5620, 73.7880),
      multiplier: 1.8,
      radiusMeters: 450,
      color: Color(0xFFEF4444),
    ),
    DemandZone(
      name: 'Tech Park South',
      center: ll.LatLng(18.5530, 73.7820),
      multiplier: 1.4,
      radiusMeters: 380,
      color: Color(0xFFF59E0B),
    ),
    DemandZone(
      name: 'Brewery Lane',
      center: ll.LatLng(18.5680, 73.7920),
      multiplier: 1.6,
      radiusMeters: 400,
      color: Color(0xFFFF9238),
    ),
  ];

  bool get _effectiveIsDark =>
      widget.isDark ?? OrbitPartnerPalette.of(context).isDark;

  @override
  void initState() {
    super.initState();

    _moveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addListener(_onAnimationTick);

    partnerLocationService.setActiveBookingId(widget.activeBookingId);
    _initLocation();
  }

  @override
  void didUpdateWidget(covariant OrbitMapWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.activeBookingId != oldWidget.activeBookingId) {
      partnerLocationService.setActiveBookingId(widget.activeBookingId);
    }

    if (widget.isOnline != oldWidget.isOnline) {
      if (widget.isOnline || widget.isNavigating) {
        partnerLocationService.startTracking(
          sendToBackend: true,
          bookingId: widget.activeBookingId,
        );
      } else {
        partnerLocationService.stopTracking();
      }
      _updatePartnerMarker();
    }

    if (widget.destination != oldWidget.destination) {
      if (widget.destination != null) {
        _calculateRoute(widget.destination!);
      } else {
        setState(() => _activeRoute = null);
        _scheduleAnnotationSync();
      }
    } else if (_pinsSignature(widget.clientPins) !=
            _pinsSignature(oldWidget.clientPins) ||
        _zonesSignature(widget.demandZones) !=
            _zonesSignature(oldWidget.demandZones) ||
        widget.destinationAddress != oldWidget.destinationAddress ||
        widget.isDark != oldWidget.isDark) {
      if (widget.isDark != oldWidget.isDark) {
        _imagesRegistered = false;
      }
      _scheduleAnnotationSync();
    }
  }

  String _pinsSignature(List<Map<String, dynamic>>? pins) {
    if (pins == null || pins.isEmpty) return '';
    return pins
        .map((p) =>
            '${p['lat'] ?? p['latitude']},${p['lng'] ?? p['longitude']},${p['price'] ?? p['pkg']},${p['isLiveClient']}')
        .join('|');
  }

  String _zonesSignature(List<DemandZone>? zones) {
    if (zones == null || zones.isEmpty) return '';
    return zones
        .map((z) =>
            '${z.name}:${z.center.latitude},${z.center.longitude}:${z.radiusMeters}')
        .join('|');
  }

  @override
  void dispose() {
    _locSub?.cancel();
    _moveAnimController.removeListener(_onAnimationTick);
    _moveAnimController.dispose();
    _mapController?.onSymbolTapped.remove(_handleSymbolTap);
    super.dispose();
  }

  void _onAnimationTick() {
    if (!mounted) return;
    final t = Curves.easeOutCubic.transform(_moveAnimController.value);
    final lat = _animStartPos.latitude +
        (_targetPosition.latitude - _animStartPos.latitude) * t;
    final lng = _animStartPos.longitude +
        (_targetPosition.longitude - _animStartPos.longitude) * t;
    final heading =
        _animStartHeading + (_targetHeading - _animStartHeading) * t;

    _currentPosition = ll.LatLng(lat, lng);
    _currentHeading = heading;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_moveAnimController.isCompleted || nowMs - _lastMarkerUpdateMs >= 100) {
      _lastMarkerUpdateMs = nowMs;
      _updatePartnerMarker();
    }
  }

  Future<void> _initLocation() async {
    final granted = await partnerLocationService.hasGrantedPermission();
    final loc = await partnerLocationService.getCurrentLocation();
    final grantedNow =
        granted || await partnerLocationService.hasGrantedPermission();
    if (!mounted) return;

    setState(() {
      _hasLocationPermission = grantedNow;
      _currentPosition = loc.position;
      _targetPosition = loc.position;
      _currentHeading = loc.heading;
      _targetHeading = loc.heading;
    });

    if (_mapController != null && widget.destination == null) {
      try {
        await _mapController!.animateCamera(
          ml.CameraUpdate.newLatLngZoom(
              _toMl(_currentPosition), MapConfig.defaultZoom),
        );
      } catch (_) {}
    }

    if (widget.isOnline || widget.isNavigating) {
      await partnerLocationService.startTracking(
        sendToBackend: true,
        bookingId: widget.activeBookingId,
      );
    }

    _locSub = partnerLocationService.onLocationChanged.listen((updated) {
      if (!mounted) return;
      _onNewLocation(updated);
    });

    if (widget.destination != null) {
      await _calculateRoute(widget.destination!);
    } else {
      _scheduleAnnotationSync();
    }
  }

  void _onNewLocation(PartnerLocation loc) {
    _animStartPos = _currentPosition;
    _animStartHeading = _currentHeading;
    _targetPosition = loc.position;
    _targetHeading = loc.heading;

    _moveAnimController
      ..reset()
      ..forward();
  }

  Future<void> _calculateRoute(ll.LatLng dest) async {
    final route = await _routingService.getRoute(
      origin: _currentPosition,
      destination: dest,
    );

    if (!mounted) return;
    setState(() {
      _activeRoute = route;
    });
    widget.onRouteUpdated?.call(route);
    _scheduleAnnotationSync();

    if (_mapController != null && route.points.length > 1) {
      await _fitRouteBounds(route.points);
    }
  }

  Future<void> _fitRouteBounds(List<ll.LatLng> points) async {
    final controller = _mapController;
    if (controller == null || points.isEmpty) return;

    double south = points.first.latitude;
    double north = points.first.latitude;
    double west = points.first.longitude;
    double east = points.first.longitude;

    for (final pt in points) {
      if (pt.latitude < south) south = pt.latitude;
      if (pt.latitude > north) north = pt.latitude;
      if (pt.longitude < west) west = pt.longitude;
      if (pt.longitude > east) east = pt.longitude;
    }

    try {
      await controller.animateCamera(
        ml.CameraUpdate.newLatLngBounds(
          ml.LatLngBounds(
            southwest: ml.LatLng(south, west),
            northeast: ml.LatLng(north, east),
          ),
          left: 48,
          top: 120,
          right: 48,
          bottom: widget.controlsBottomOffset + 24,
        ),
      );
    } catch (_) {}
  }

  Future<void> _onMapCreated(ml.MapLibreMapController controller) async {
    _mapController = controller;
    controller.onSymbolTapped.add(_handleSymbolTap);
  }

  Future<void> _onStyleLoaded() async {
    if (!mounted || _mapController == null) return;
    _styleLoaded = true;
    await _registerOrbitImages();
    _scheduleAnnotationSync();

    if (_activeRoute != null && _activeRoute!.points.length > 1) {
      await _fitRouteBounds(_activeRoute!.points);
    } else if (widget.destination == null) {
      try {
        await _mapController!.animateCamera(
          ml.CameraUpdate.newLatLngZoom(
            _toMl(_currentPosition),
            widget.isNavigating ? 15.8 : MapConfig.defaultZoom,
          ),
        );
      } catch (_) {}
    }
  }

  Future<void> _registerOrbitImages() async {
    final controller = _mapController;
    if (controller == null || _imagesRegistered) return;

    final dark = mounted ? _effectiveIsDark : false;
    try {
      final partnerBytes = await _renderPinBitmap(
        fillColor: dark ? const Color(0xFF04061B) : const Color(0xFFFFFFFF),
        ringColor: const Color(0xFFFF7100),
        coreColor: const Color(0xFFFF7100),
        hasDirectionTip: true,
      );
      final clientBytes = await _renderPinBitmap(
        fillColor: dark ? const Color(0xFF04061B) : const Color(0xFFFFFFFF),
        ringColor: dark ? const Color(0xFFFCF5E3) : const Color(0xFF04061B),
        coreColor: const Color(0xFFFF7100),
      );
      final liveClientBytes = await _renderPinBitmap(
        fillColor: dark ? const Color(0xFF04061B) : const Color(0xFFFFFFFF),
        ringColor: const Color(0xFF15803D),
        coreColor: const Color(0xFF15803D),
      );
      final destBytes = await _renderPinBitmap(
        fillColor: const Color(0xFF04061B),
        ringColor: const Color(0xFFFCF5E3),
        coreColor: const Color(0xFFFF7100),
        isDiamond: true,
      );

      await Future.wait([
        controller.addImage(_partnerPinId, partnerBytes),
        controller.addImage(_clientPinId, clientBytes),
        controller.addImage(_clientLivePinId, liveClientBytes),
        controller.addImage(_destPinId, destBytes),
      ]);
      _imagesRegistered = true;
    } catch (_) {}
  }

  Future<Uint8List> _renderPinBitmap({
    required Color fillColor,
    required Color ringColor,
    required Color coreColor,
    bool isDiamond = false,
    bool hasDirectionTip = false,
  }) async {
    const double size = 64.0;
    const double center = size / 2;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    if (hasDirectionTip) {
      final tipPaint = Paint()..color = ringColor;
      final tipPath = Path()
        ..moveTo(center, 4)
        ..lineTo(center - 10, 19)
        ..lineTo(center + 10, 19)
        ..close();
      canvas.drawPath(tipPath, tipPaint);
    }

    if (isDiamond) {
      canvas.save();
      canvas.translate(center, center);
      canvas.rotate(0.785398); // 45 deg
      final rect = Rect.fromCenter(center: Offset.zero, width: 32, height: 32);
      final rRect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rRect, Paint()..color = fillColor);
      canvas.drawRRect(
        rRect,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      canvas.restore();
      canvas.drawCircle(
        const Offset(center, center),
        6,
        Paint()..color = coreColor,
      );
    } else {
      canvas.drawCircle(
        const Offset(center, center),
        22,
        Paint()..color = fillColor,
      );
      canvas.drawCircle(
        const Offset(center, center),
        20,
        Paint()
          ..color = ringColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      canvas.drawCircle(
        const Offset(center, center),
        7,
        Paint()..color = coreColor,
      );
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  void _scheduleAnnotationSync() {
    if (!_styleLoaded || _mapController == null) return;
    if (_syncInFlight) {
      _pendingSync = true;
      return;
    }
    _syncAllAnnotations();
  }

  Future<void> _syncAllAnnotations() async {
    final controller = _mapController;
    if (controller == null || !_styleLoaded || !mounted) return;

    _syncInFlight = true;
    try {
      await _syncDemandZones(controller);
      await _syncRouteLines(controller);
      await _syncClientAndDestinationSymbols(controller);
      await _updatePartnerMarker();
    } catch (_) {
    } finally {
      _syncInFlight = false;
      if (_pendingSync && mounted) {
        _pendingSync = false;
        _syncAllAnnotations();
      }
    }
  }

  Future<void> _syncDemandZones(ml.MapLibreMapController controller) async {
    if (_demandCircles.isNotEmpty) {
      await controller.removeCircles(List<ml.Circle>.from(_demandCircles));
      _demandCircles.clear();
    }

    final zones = widget.demandZones ?? _defaultDemandZones;
    final options = zones
        .map(
          (z) => ml.CircleOptions(
            geometry: _toMl(z.center),
            circleRadius: (z.radiusMeters / 12.0).clamp(18.0, 48.0),
            circleColor: _toHex(z.color),
            circleOpacity: 0.16,
            circleStrokeWidth: 1.5,
            circleStrokeColor: _toHex(z.color),
            circleStrokeOpacity: 0.55,
          ),
        )
        .toList();

    if (options.isNotEmpty) {
      final created = await controller.addCircles(options);
      _demandCircles.addAll(created);
    }
  }

  Future<void> _syncRouteLines(ml.MapLibreMapController controller) async {
    if (_routeLines.isNotEmpty) {
      await controller.removeLines(List<ml.Line>.from(_routeLines));
      _routeLines.clear();
    }

    final route = _activeRoute;
    if (route == null || route.points.length < 2) return;

    final geometry = route.points.map(_toMl).toList();
    final created = await controller.addLines([
      ml.LineOptions(
        geometry: geometry,
        lineColor: '#FF7100',
        lineWidth: 10.0,
        lineOpacity: 0.24,
      ),
      ml.LineOptions(
        geometry: geometry,
        lineColor: '#FF7100',
        lineWidth: 4.5,
        lineOpacity: 0.96,
      ),
    ]);
    _routeLines.addAll(created);
  }

  Future<void> _syncClientAndDestinationSymbols(
    ml.MapLibreMapController controller,
  ) async {
    // Clear existing client & destination symbols (preserve partner symbol)
    for (final symbol in List<ml.Symbol>.from(controller.symbols)) {
      if (symbol.id != _partnerSymbol?.id) {
        await controller.removeSymbol(symbol);
      }
    }
    _destinationSymbol = null;
    _pinDataBySymbolId.clear();

    final dark = mounted ? _effectiveIsDark : false;
    final labelColor = dark ? '#FCF5E3' : '#04061B';
    final haloColor = dark ? '#04061B' : '#FFFFFF';

    final pins = widget.clientPins ?? [];
    for (final cl in pins) {
      final lat = (cl['lat'] as num?)?.toDouble() ??
          (cl['latitude'] as num?)?.toDouble() ??
          (_currentPosition.latitude +
              (((cl['xRatio'] as num?)?.toDouble() ?? 0.5) - 0.5) * 0.035);
      final lng = (cl['lng'] as num?)?.toDouble() ??
          (cl['longitude'] as num?)?.toDouble() ??
          (_currentPosition.longitude +
              (((cl['yRatio'] as num?)?.toDouble() ?? 0.5) - 0.5) * 0.035);

      final name = cl['clientName']?.toString() ??
          cl['name']?.toString() ??
          'Client Shoot';
      final pkg = cl['price'] != null
          ? '₹${cl['price']}'
          : (cl['pkg']?.toString() ?? '₹1,999');
      final isLive =
          cl['isLiveClient'] == true || (cl['job']?['isLiveClient'] == true);

      final symbol = await controller.addSymbol(
        ml.SymbolOptions(
          geometry: ml.LatLng(lat, lng),
          iconImage: isLive ? _clientLivePinId : _clientPinId,
          iconSize: 0.72,
          textField: '$name • $pkg',
          textSize: 11.0,
          textColor: labelColor,
          textHaloColor: haloColor,
          textHaloWidth: 1.8,
          textOffset: const Offset(0, 1.5),
          textAnchor: 'top',
        ),
        {'pin': cl},
      );
      _pinDataBySymbolId[symbol.id] = cl;
    }

    if (widget.destination != null) {
      final destTitle = widget.destinationAddress ?? 'Shoot Location';
      final eta = _activeRoute?.formattedArrivalTime ?? 'ETA';
      _destinationSymbol = await controller.addSymbol(
        ml.SymbolOptions(
          geometry: _toMl(widget.destination!),
          iconImage: _destPinId,
          iconSize: 0.85,
          textField: '$destTitle ($eta)',
          textSize: 12.0,
          textColor: labelColor,
          textHaloColor: haloColor,
          textHaloWidth: 2.0,
          textOffset: const Offset(0, 1.6),
          textAnchor: 'top',
        ),
      );
    }
  }

  Future<void> _updatePartnerMarker() async {
    final controller = _mapController;
    if (controller == null || !_styleLoaded || !mounted || _markerUpdateInFlight) {
      return;
    }

    _markerUpdateInFlight = true;
    final mlPos = _toMl(_currentPosition);
    final pulseColor = widget.isOnline ? '#FF7100' : '#9C9892';

    try {
      if (_partnerPulseCircle == null) {
        _partnerPulseCircle = await controller.addCircle(
          ml.CircleOptions(
            geometry: mlPos,
            circleRadius: widget.isOnline ? 16.0 : 11.0,
            circleColor: pulseColor,
            circleOpacity: widget.isOnline ? 0.22 : 0.14,
            circleStrokeWidth: 1.5,
            circleStrokeColor: pulseColor,
            circleStrokeOpacity: 0.55,
          ),
        );
      } else {
        await controller.updateCircle(
          _partnerPulseCircle!,
          ml.CircleOptions(
            geometry: mlPos,
            circleRadius: widget.isOnline ? 16.0 : 11.0,
            circleColor: pulseColor,
            circleOpacity: widget.isOnline ? 0.22 : 0.14,
            circleStrokeColor: pulseColor,
          ),
        );
      }

      if (_partnerSymbol == null) {
        _partnerSymbol = await controller.addSymbol(
          ml.SymbolOptions(
            geometry: mlPos,
            iconImage: _partnerPinId,
            iconSize: 0.80,
            iconRotate: _currentHeading,
          ),
        );
      } else {
        await controller.updateSymbol(
          _partnerSymbol!,
          ml.SymbolOptions(
            geometry: mlPos,
            iconRotate: _currentHeading,
          ),
        );
      }
    } catch (_) {
    } finally {
      _markerUpdateInFlight = false;
    }
  }

  void _handleSymbolTap(ml.Symbol symbol) {
    if (symbol.id == _partnerSymbol?.id ||
        symbol.id == _destinationSymbol?.id) {
      return;
    }

    final raw = _pinDataBySymbolId[symbol.id] ??
        symbol.data?['pin'] as Map<String, dynamic>?;
    if (raw == null) return;

    HapticFeedback.selectionClick();
    final job = raw['job'];
    if (job is Map<String, dynamic>) {
      widget.onClientPinTap?.call(raw);
    } else {
      widget.onClientPinTap?.call(raw);
    }
  }

  Future<void> _recenterOnPartner() async {
    HapticFeedback.lightImpact();
    try {
      await _mapController?.animateCamera(
        ml.CameraUpdate.newLatLngZoom(
          _toMl(_currentPosition),
          widget.isNavigating ? 16.0 : MapConfig.defaultZoom,
        ),
      );
    } catch (_) {}
    widget.onRecenterPressed?.call();
  }

  ml.LatLng _toMl(ll.LatLng pt) => ml.LatLng(pt.latitude, pt.longitude);

  String _toHex(Color c) {
    final argb = c.toARGB32() & 0x00FFFFFF;
    return '#${argb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final dark = _effectiveIsDark;

    return Stack(
      children: [
        // ── 1. MapLibre GL Vector Map ───────────────────────────────────────
        if (OrbitMapWorkspace.previewBackdropBuilder != null)
          Positioned.fill(
            child: OrbitMapWorkspace.previewBackdropBuilder!(
              context,
              dark,
              widget.destination != null,
            ),
          )
        else
          RepaintBoundary(
            child: ml.MapLibreMap(
              key: ValueKey('partner_map_$dark'),
              styleString: MapConfig.activeStyleUrl(isDark: dark),
              initialCameraPosition: ml.CameraPosition(
                target: _toMl(_currentPosition),
                zoom: widget.isNavigating ? 15.8 : MapConfig.defaultZoom,
              ),
              onMapCreated: _onMapCreated,
              onStyleLoadedCallback: _onStyleLoaded,
              compassEnabled: true,
              compassViewPosition: ml.CompassViewPosition.topLeft,
              attributionButtonPosition:
                  ml.AttributionButtonPosition.bottomRight,
              rotateGesturesEnabled: true,
              tiltGesturesEnabled: true,
              myLocationEnabled: _hasLocationPermission,
              myLocationTrackingMode: _hasLocationPermission
                  ? (widget.isNavigating
                      ? ml.MyLocationTrackingMode.trackingCompass
                      : ml.MyLocationTrackingMode.tracking)
                  : ml.MyLocationTrackingMode.none,
              myLocationRenderMode: _hasLocationPermission
                  ? ml.MyLocationRenderMode.compass
                  : ml.MyLocationRenderMode.normal,
              annotationOrder: const [
                ml.AnnotationType.circle,
                ml.AnnotationType.line,
                ml.AnnotationType.symbol,
                ml.AnnotationType.fill,
              ],
              annotationConsumeTapEvents: const [
                ml.AnnotationType.symbol,
              ],
            ),
          ),

        // ── 2. Optional Top Venue Pill (matching screenshot style) ─────────
        if (widget.showVenuePill &&
            widget.destination != null &&
            widget.destinationAddress != null)
          Positioned(
            top: MediaQuery.of(context).padding.top + 68,
            left: 56,
            right: 56,
            child: Center(
              child: GestureDetector(
                onTap: () {
                  final route = _activeRoute;
                  if (route != null && route.points.length > 1) {
                    _fitRouteBounds(route.points);
                  } else {
                    _recenterOnPartner();
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.borderSubtle),
                    boxShadow: palette.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          widget.destinationAddress!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: OrbitTypography.labelMedium.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: palette.textSecondary,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

        // ── 3. Active Navigation ETA Pill (when routing to shoot) ──────────
        if (widget.destination != null && _activeRoute != null)
          Positioned(
            left: 72,
            right: 72,
            bottom: widget.controlsBottomOffset + 4,
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: palette.primary.withValues(alpha: 0.25),
                    width: 1.0,
                  ),
                  boxShadow: palette.cardShadow,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.navigation_rounded,
                      color: palette.accentText,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${_activeRoute!.formattedDistance} · ${_activeRoute!.formattedDuration} · ETA ${_activeRoute!.formattedArrivalTime}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: OrbitTypography.caption.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // ── 4. Floating Map Action Controls ────────────────────────────────
        Positioned(
          right: 16,
          bottom: widget.controlsBottomOffset,
          child: Material(
            color: palette.surface,
            shape: const CircleBorder(),
            elevation: 0,
            child: InkWell(
              onTap: _recenterOnPartner,
              customBorder: const CircleBorder(),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.borderSubtle, width: 1),
                  boxShadow: palette.cardShadow,
                ),
                child: Icon(
                  Icons.my_location_rounded,
                  color: palette.accentText,
                  size: 21,
                ),
              ),
            ),
          ),
        ),

        Positioned(
          left: 16,
          bottom: widget.controlsBottomOffset,
          child: Material(
            color: palette.surface,
            shape: const CircleBorder(),
            elevation: 0,
            child: InkWell(
              onTap: widget.onSafetyPressed,
              customBorder: const CircleBorder(),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette.danger.withValues(alpha: 0.24),
                    width: 1,
                  ),
                  boxShadow: palette.cardShadow,
                ),
                child: Icon(
                  Icons.shield_outlined,
                  color: palette.danger,
                  size: 21,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

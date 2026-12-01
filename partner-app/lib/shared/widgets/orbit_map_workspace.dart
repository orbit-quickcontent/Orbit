import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../core/config/map_config.dart';
import '../../features/map/data/routing_service.dart';
import '../../services/location_service.dart';

class DemandZone {
  final String name;
  final LatLng center;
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
  final bool isOnline;
  final bool isNavigating;
  final LatLng? destination;
  final String? destinationAddress;
  final VoidCallback? onMenuPressed;
  final VoidCallback? onSearchPressed;
  final VoidCallback? onSafetyPressed;
  final VoidCallback? onRecenterPressed;
  final VoidCallback? onNearbyClientsPressed;
  final List<DemandZone>? demandZones;
  final List<Map<String, dynamic>>? clientPins;
  final void Function(Map<String, dynamic>)? onClientPinTap;

  const OrbitMapWorkspace({
    super.key,
    required this.isOnline,
    this.isNavigating = false,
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
  });

  @override
  State<OrbitMapWorkspace> createState() => _OrbitMapWorkspaceState();
}

class _OrbitMapWorkspaceState extends State<OrbitMapWorkspace>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  final RoutingService _routingService = RoutingService();

  // Partner position & heading
  LatLng _currentPosition = const LatLng(MapConfig.defaultLat, MapConfig.defaultLng);
  LatLng _targetPosition = const LatLng(MapConfig.defaultLat, MapConfig.defaultLng);
  double _currentHeading = 0.0;
  double _targetHeading = 0.0;

  // Active Route
  RouteResult? _activeRoute;

  // Position interpolation animation
  late AnimationController _moveAnimController;
  LatLng _animStartPos = const LatLng(MapConfig.defaultLat, MapConfig.defaultLng);

  // Radar Pulse animation
  late AnimationController _pulseController;

  StreamSubscription<PartnerLocation>? _locSub;

  final List<DemandZone> _defaultDemandZones = [
    const DemandZone(
      name: 'High Street Hub',
      center: LatLng(18.5620, 73.7880),
      multiplier: 1.8,
      radiusMeters: 450,
      color: Color(0xFFEF4444),
    ),
    const DemandZone(
      name: 'Tech Park South',
      center: LatLng(18.5530, 73.7820),
      multiplier: 1.4,
      radiusMeters: 380,
      color: Color(0xFFF59E0B),
    ),
    const DemandZone(
      name: 'Brewery Lane',
      center: LatLng(18.5680, 73.7920),
      multiplier: 1.6,
      radiusMeters: 400,
      color: Color(0xFFFF9238),
    ),
  ];

  @override
  void initState() {
    super.initState();

    _moveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _initLocation();
  }

  @override
  void didUpdateWidget(covariant OrbitMapWorkspace oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.destination != oldWidget.destination && widget.destination != null) {
      _calculateRoute(widget.destination!);
    } else if (widget.destination == null && oldWidget.destination != null) {
      setState(() => _activeRoute = null);
    }
  }

  @override
  void dispose() {
    _locSub?.cancel();
    _moveAnimController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    final loc = await partnerLocationService.getCurrentLocation();
    if (!mounted) return;

    setState(() {
      _currentPosition = loc.position;
      _targetPosition = loc.position;
      _currentHeading = loc.heading;
      _targetHeading = loc.heading;
    });

    try {
      _mapController.move(_currentPosition, MapConfig.defaultZoom);
    } catch (_) {}

    if (widget.isOnline) {
      await partnerLocationService.startTracking();
    }

    _locSub = partnerLocationService.onLocationChanged.listen((loc) {
      if (!mounted) return;
      _onNewLocation(loc);
    });

    if (widget.destination != null) {
      _calculateRoute(widget.destination!);
    }
  }

  void _onNewLocation(PartnerLocation loc) {
    _animStartPos = _currentPosition;
    _targetPosition = loc.position;
    _targetHeading = loc.heading;

    _moveAnimController.reset();
    _moveAnimController.forward();

    _moveAnimController.addListener(() {
      if (!mounted) return;
      final t = CurvedAnimation(parent: _moveAnimController, curve: Curves.easeOutCubic).value;
      final lat = _animStartPos.latitude + (_targetPosition.latitude - _animStartPos.latitude) * t;
      final lng = _animStartPos.longitude + (_targetPosition.longitude - _animStartPos.longitude) * t;
      final head = _currentHeading + (_targetHeading - _currentHeading) * t;

      setState(() {
        _currentPosition = LatLng(lat, lng);
        _currentHeading = head;
      });
    });
  }

  Future<void> _calculateRoute(LatLng dest) async {
    final route = await _routingService.getRoute(
      origin: _currentPosition,
      destination: dest,
    );

    if (mounted) {
      setState(() {
        _activeRoute = route;
      });

      // Fit route bounds
      if (route.points.length > 1) {
        final bounds = LatLngBounds.fromPoints(route.points);
        try {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.only(top: 100, bottom: 260, left: 50, right: 50),
            ),
          );
        } catch (_) {}
      }
    }
  }

  void _recenterOnPartner() {
    HapticFeedback.lightImpact();
    try {
      _mapController.move(_currentPosition, MapConfig.defaultZoom);
    } catch (_) {}
    widget.onRecenterPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final zones = widget.demandZones ?? _defaultDemandZones;

    // Convert raw client pins into LatLng markers
    final clientMarkers = _buildClientMarkers();

    return Stack(
      children: [
        // ── 1. MapLibre / OpenStreetMap Vector Tile Layer ──────────────────
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _currentPosition,
            initialZoom: MapConfig.defaultZoom,
            minZoom: 4,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            // Dark Matter / Voyager Tile Provider
            TileLayer(
              urlTemplate: MapConfig.darkTileUrl,
              subdomains: MapConfig.subdomains,
              userAgentPackageName: 'app.orbit.partner',
              maxZoom: 19,
              tileBuilder: (context, tileWidget, tile) {
                return ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    0.9, 0, 0, 0, 0,
                    0, 0.9, 0, 0, 0,
                    0, 0, 0.9, 0, 0,
                    0, 0, 0, 1, 0,
                  ]),
                  child: tileWidget,
                );
              },
            ),

            // Demand Hotspot Circles
            CircleLayer(
              circles: zones.map((z) {
                return CircleMarker(
                  point: z.center,
                  radius: z.radiusMeters / 10.0,
                  useRadiusInMeter: false,
                  color: z.color.withValues(alpha: 0.15),
                  borderColor: z.color.withValues(alpha: 0.45),
                  borderStrokeWidth: 1.5,
                );
              }).toList(),
            ),

            // Active OSRM Route Polyline
            if (_activeRoute != null && _activeRoute!.points.isNotEmpty) ...[
              // Outer glow line
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _activeRoute!.points,
                    color: const Color(0xFFFF7100).withValues(alpha: 0.35),
                    strokeWidth: 9.0,
                    strokeCap: StrokeCap.round,
                    strokeJoin: StrokeJoin.round,
                  ),
                  // Core crisp line
                  Polyline(
                    points: _activeRoute!.points,
                    color: const Color(0xFFFF7100),
                    strokeWidth: 4.5,
                    strokeCap: StrokeCap.round,
                    strokeJoin: StrokeJoin.round,
                  ),
                ],
              ),
            ],

            // Dynamic Client Shoot Pins Layer
            MarkerLayer(
              markers: clientMarkers,
            ),

            // Destination Marker & Floating Arrival ETA Badge
            if (widget.destination != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: widget.destination!,
                    width: 140,
                    height: 80,
                    child: _DestinationMarker(
                      arrivalText: _activeRoute?.formattedArrivalTime ?? 'Arrival',
                      etaText: _activeRoute?.formattedDuration ?? 'Calculating...',
                      address: widget.destinationAddress ?? 'Shoot Location',
                    ),
                  ),
                ],
              ),

            // Smooth Live Partner Vehicle Marker
            MarkerLayer(
              markers: [
                Marker(
                  point: _currentPosition,
                  width: 70,
                  height: 70,
                  child: _PartnerVehicleMarker(
                    heading: _currentHeading,
                    isOnline: widget.isOnline,
                    pulseValue: _pulseController.value,
                  ),
                ),
              ],
            ),
          ],
        ),

        // ── 2. Floating Map Action Controls ────────────────────────────────
        // Recenter / Locate Me Button (Right side)
        Positioned(
          right: 16,
          bottom: 240,
          child: GestureDetector(
            onTap: _recenterOnPartner,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF04061B),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFF0B2A38), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.my_location_rounded,
                color: Color(0xFFFF7100),
                size: 22,
              ),
            ),
          ),
        ),

        // Safety Shield Button (Bottom-Left above sheet)
        Positioned(
          left: 16,
          bottom: 240,
          child: GestureDetector(
            onTap: widget.onSafetyPressed,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFF04061B),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.4), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: Color(0xFFEF4444),
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Marker> _buildClientMarkers() {
    final markers = <Marker>[];
    final pins = widget.clientPins ?? [];

    for (final cl in pins) {
      final lat = cl['lat'] as double? ?? cl['latitude'] as double? ?? (18.5596 + ((cl['xRatio'] as double? ?? 0.5) - 0.5) * 0.04);
      final lng = cl['lng'] as double? ?? cl['longitude'] as double? ?? (73.7857 + ((cl['yRatio'] as double? ?? 0.5) - 0.5) * 0.04);
      final name = cl['clientName'] ?? cl['name'] ?? 'Client Shoot';
      final pkg = cl['price'] != null ? '₹${cl['price']}' : (cl['pkg'] ?? '₹1,999');

      markers.add(
        Marker(
          point: LatLng(lat, lng),
          width: 140,
          height: 50,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              if (cl['job'] != null) {
                widget.onClientPinTap?.call(cl['job']);
              } else {
                widget.onClientPinTap?.call(cl);
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF04061B).withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFF7100).withValues(alpha: 0.6), width: 1.2),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 8),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF22C55E)),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          name,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        pkg,
                        style: const TextStyle(color: Color(0xFFFF7100), fontSize: 10, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFFF7100),
                    boxShadow: [BoxShadow(color: Color(0xFFFF7100), blurRadius: 4)],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return markers;
  }
}

/// Sleek Mobility Vehicle / Rider Marker (Uber-style 3D Car / Creator Icon)
class _PartnerVehicleMarker extends StatelessWidget {
  final double heading;
  final bool isOnline;
  final double pulseValue;

  const _PartnerVehicleMarker({
    required this.heading,
    required this.isOnline,
    required this.pulseValue,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: AlwaysStoppedAnimation(pulseValue),
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Radar pulse waves when online
            if (isOnline) ...[
              Container(
                width: 32 + (pulseValue * 36),
                height: 32 + (pulseValue * 36),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFF7100).withValues(alpha: (1.0 - pulseValue).clamp(0.0, 1.0) * 0.4),
                    width: 1.5,
                  ),
                ),
              ),
              Container(
                width: 22 + (((pulseValue + 0.5) % 1.0) * 28),
                height: 22 + (((pulseValue + 0.5) % 1.0) * 28),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFF7100).withValues(alpha: (1.0 - ((pulseValue + 0.5) % 1.0)).clamp(0.0, 1.0) * 0.3),
                    width: 1.2,
                  ),
                ),
              ),
            ],

            // Directional Vehicle Marker
            Transform.rotate(
              angle: (heading * math.pi) / 180.0,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF04061B),
                  border: Border.all(color: const Color(0xFFFF7100), width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF7100).withValues(alpha: 0.4),
                      blurRadius: 12,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: const Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Forward orientation arrow
                      Positioned(
                        top: 2,
                        child: Icon(Icons.arrow_drop_up_rounded, color: Color(0xFFFF7100), size: 18),
                      ),
                      Icon(
                        Icons.videocam_rounded,
                        color: Colors.white,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Uber-style Destination Pin & Floating Arrival ETA Badge
class _DestinationMarker extends StatelessWidget {
  final String arrivalText;
  final String etaText;
  final String address;

  const _DestinationMarker({
    required this.arrivalText,
    required this.etaText,
    required this.address,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Floating Arrival Card (Reference image 2)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Arrival',
                style: TextStyle(color: Color(0xFF8C877B), fontSize: 9.5, fontWeight: FontWeight.w600),
              ),
              Text(
                arrivalText,
                style: const TextStyle(color: Colors.black, fontSize: 13, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Destination Black Diamond Pin
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 4,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

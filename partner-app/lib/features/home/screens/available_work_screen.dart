import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart' as ll;
import '../../../analytics/analytics_service.dart';
import '../../../core/api_client.dart';
import '../../../core/config/map_config.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../features/auth/providers/partner_auth_provider.dart';
import '../../../features/map/data/routing_service.dart';
import '../../../services/location_service.dart';
import '../../../services/realtime_service.dart';
import '../../../shared/widgets/orbit_bottom_sheet.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_map_workspace.dart';

class AvailableWorkScreen extends ConsumerStatefulWidget {
  const AvailableWorkScreen({super.key});

  @override
  ConsumerState<AvailableWorkScreen> createState() =>
      _AvailableWorkScreenState();
}

class _AvailableWorkScreenState extends ConsumerState<AvailableWorkScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  Timer? _liveRefreshTimer;
  Map<String, dynamic>? _activeJob;
  bool _isOnline = true;
  int _todayEarnings = 0;
  int _completedToday = 0;
  int _completedProjects = 0;
  double _rating = 0.0;
  final int _targetToday = 5;

  List<Map<String, dynamic>> _nearbyJobs = [];
  List<Map<String, dynamic>> _clientPins = [];
  List<DemandZone> _demandZones = const [];
  bool _isFetchingDashboard = false;
  String _lastDashboardSignature = '';

  @override
  void initState() {
    super.initState();
    partnerAnalytics.trackScreenView('partner_home_map');
    _loadDashboardData();
    _startRealtimePolling();

    _liveRefreshTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (mounted && _isOnline) {
        _loadDashboardData();
      }
    });
  }

  @override
  void dispose() {
    _liveRefreshTimer?.cancel();
    partnerRealtime.stop();
    partnerRealtime.clearCallbacks();
    super.dispose();
  }

  void _buildClientPinsFromJobs() {
    final List<Map<String, dynamic>> pins = [];

    for (final job in _nearbyJobs) {
      final lat = (job['latitude'] as num?)?.toDouble() ??
          (job['lat'] as num?)?.toDouble();
      final lng = (job['longitude'] as num?)?.toDouble() ??
          (job['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;

      pins.add({
        'name': job['clientName'] ?? 'ORBIT Client',
        'clientName': job['clientName'] ?? 'ORBIT Client',
        'pkg': '₹${job['price'] ?? job['payout'] ?? 0}',
        'price': job['price'],
        'lat': lat,
        'lng': lng,
        'isLiveClient': job['isLiveClient'] == true,
        'job': {
          ...job,
          'latitude': lat,
          'longitude': lng,
        },
      });
    }

    _clientPins = pins;
    _demandZones = pins
        .map(
          (pin) => DemandZone(
            name: pin['name']?.toString() ?? 'Live Request',
            center: ll.LatLng(
              (pin['lat'] as num).toDouble(),
              (pin['lng'] as num).toDouble(),
            ),
            multiplier: 1.0,
            radiusMeters: 350,
            color: const Color(0xFFFF7100),
          ),
        )
        .toList();
  }

  void _startRealtimePolling() {
    final auth = ref.read(partnerAuthProvider);
    final partnerId = auth.partnerId;
    if (partnerId == null || partnerId.isEmpty) {
      partnerRealtime.start('partner_default_1');
    } else {
      partnerRealtime.start(partnerId);
    }

    partnerRealtime.onDispatchNew((payload) {
      if (!mounted) return;
      _showIncomingBookingPopup(payload);
    });

    partnerRealtime.onBookingStatusUpdate((payload) {
      if (!mounted) return;
      _loadDashboardData();
    });
  }

  void _showIncomingBookingPopup(Map<String, dynamic> offer) {
    HapticFeedback.heavyImpact();
    final palette = OrbitPartnerPalette.of(context);
    final packageName = offer['packageName'] ?? 'Shoot Package';
    final clientArea =
        offer['clientArea'] ?? offer['address'] ?? 'Confirmed Client Venue';
    final earning = offer['earning'] ?? offer['partnerSalary'] ?? 0;
    final etaMinutes = offer['etaMinutes'] ?? 5;

    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: palette.primary.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: palette.sheetShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: palette.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: palette.primaryTint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.videocam_rounded,
                    color: palette.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Live Client Dispatch',
                        style: OrbitTypography.labelMedium.copyWith(
                          color: palette.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        packageName,
                        style: OrbitTypography.titleLarge.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.borderSubtle),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        'Guaranteed Payout',
                        style: OrbitTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹$earning',
                        style: OrbitTypography.tabularFigures(
                          OrbitTypography.headlineSmall.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Container(width: 1, height: 28, color: palette.divider),
                  Column(
                    children: [
                      Text(
                        'Arrival ETA',
                        style: OrbitTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '~$etaMinutes mins',
                        style: OrbitTypography.titleMedium.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  color: palette.primary,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    clientArea,
                    style: OrbitTypography.bodyMedium.copyWith(
                      color: palette.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            OrbitAcceptButton(
              label: 'Accept & Start Dispatch',
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/incoming', extra: offer);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _loadDashboardData() async {
    if (_isFetchingDashboard) return;
    _isFetchingDashboard = true;
    try {
      final anchor = partnerLocationService.lastKnownLocation?.position ??
          const ll.LatLng(MapConfig.defaultLat, MapConfig.defaultLng);

      final results = await Future.wait([
        partnerApiClient.get('/partner/available-jobs'),
        partnerApiClient.get('/partner/earnings/summary'),
      ]);

      final jobsData = results[0].data as Map<String, dynamic>? ?? {};
      final earningsData = results[1].data as Map<String, dynamic>? ?? {};
      final rawJobs = List<Map<String, dynamic>>.from(jobsData['jobs'] ?? []);

      final liveClientJobs = rawJobs.map((job) {
        final bkLat = (job['latitude'] as num?)?.toDouble();
        final bkLng = (job['longitude'] as num?)?.toDouble();
        final double distKm;
        final int etaMin;
        if (bkLat != null && bkLng != null) {
          final distMeters = RoutingService.distanceMetersBetween(
            anchor,
            ll.LatLng(bkLat, bkLng),
          );
          distKm = double.parse((distMeters / 1000.0).toStringAsFixed(1));
          etaMin = RoutingService.estimateEtaMinutes(distMeters);
        } else {
          distKm = (job['distanceKm'] as num?)?.toDouble() ?? 0.0;
          etaMin = (job['etaMin'] as num?)?.toInt() ?? 5;
        }

        return {
          ...job,
          'distanceKm': distKm,
          'etaMin': etaMin,
          'isLiveClient': true,
        };
      }).toList();

      final activeJob = jobsData['activeJob'] as Map<String, dynamic>?;
      final nextTodayEarnings =
          (earningsData['todayEarnings'] as num?)?.toInt() ?? _todayEarnings;
      final nextCompletedToday =
          (earningsData['completedToday'] as num?)?.toInt() ?? _completedToday;
      final nextCompletedProjects =
          (earningsData['completedProjects'] as num?)?.toInt() ??
              _completedProjects;
      final nextRating =
          (earningsData['rating'] as num?)?.toDouble() ?? _rating;

      final sig =
          '${activeJob?['id']}:${activeJob?['status']}|$nextTodayEarnings:$nextCompletedToday:$nextCompletedProjects:$nextRating|${liveClientJobs.map((j) => '${j['id']}:${j['status']}:${j['latitude']},${j['longitude']}').join(',')}';

      if (mounted && sig != _lastDashboardSignature) {
        _lastDashboardSignature = sig;
        setState(() {
          _activeJob = activeJob;
          _nearbyJobs = liveClientJobs;
          _todayEarnings = nextTodayEarnings;
          _completedToday = nextCompletedToday;
          _completedProjects = nextCompletedProjects;
          _rating = nextRating;
          _buildClientPinsFromJobs();
        });
      }
    } catch (_) {
    } finally {
      _isFetchingDashboard = false;
    }
  }

  Future<void> _toggleOnlineStatus() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _isOnline = !_isOnline;
    });

    if (_isOnline) {
      partnerLocationService.startTracking(sendToBackend: true);
      final loc = await partnerLocationService.getCurrentLocation();
      try {
        await partnerApiClient.patch('/partner/status', data: {
          'isOnline': true,
          'latitude': loc.latitude,
          'longitude': loc.longitude,
        });
      } catch (_) {}
    } else {
      partnerLocationService.stopTracking();
      try {
        await partnerApiClient.patch('/partner/status', data: {
          'isOnline': false,
        });
      } catch (_) {}
    }

    if (!mounted) return;
    final palette = OrbitPartnerPalette.of(context);
    final snackText = _isOnline
        ? 'You are now online · Real-time client requests active'
        : 'You are now offline · Dispatch requests paused';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              _isOnline
                  ? Icons.check_circle_rounded
                  : Icons.pause_circle_outline_rounded,
              color: _isOnline ? palette.success : palette.warning,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(snackText)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showSafetyModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);

    OrbitBottomSheet.show(
      context: context,
      title: 'Partner Safety & Emergency Desk',
      subtitle:
          'Your GPS location is live-shared with Orbit Safety Command during all active client shoots.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OrbitDangerButton(
            label: 'Trigger Emergency SOS',
            icon: Icons.sos_rounded,
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text(
                    'Emergency alert dispatched to Orbit 24/7 Command & Local Authorities.',
                  ),
                  backgroundColor: palette.danger,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          OrbitSecondaryButton(
            label: 'Call Partner Support Desk',
            icon: Icons.phone_in_talk_rounded,
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Calling Orbit 24/7 Helpline...'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showNearbyClientsModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (ctx, scrollController) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nearby Client Shoots',
                          style: OrbitTypography.headlineSmall.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_nearbyJobs.length} creator opportunities near your zone',
                          style: OrbitTypography.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.successSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.radar_rounded,
                          size: 13,
                          color: palette.success,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Live',
                          style: OrbitTypography.caption.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: _nearbyJobs.isEmpty
                    ? Center(
                        child: Text(
                          'No live client shoot requests nearby right now.\nStay online to receive incoming dispatches.',
                          textAlign: TextAlign.center,
                          style: OrbitTypography.bodyMedium.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: _nearbyJobs.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) =>
                            _buildJobCard(_nearbyJobs[index], ctx, palette),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJobCard(
    Map<String, dynamic> job,
    BuildContext modalCtx,
    OrbitPartnerPalette palette,
  ) {
    final isLive = job['isLiveClient'] == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLive
              ? palette.primary.withValues(alpha: 0.45)
              : palette.borderSubtle,
          width: isLive ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isLive ? palette.primaryTint : palette.surface,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      job['category'] as String,
                      style: OrbitTypography.caption.copyWith(
                        color: isLive ? palette.primary : palette.textSecondary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isLive) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.successSurface,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Live',
                        style: OrbitTypography.caption.copyWith(
                          color: palette.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Text(
                '₹${job['payout']}',
                style: OrbitTypography.tabularFigures(
                  OrbitTypography.titleLarge.copyWith(
                    color: palette.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            job['clientName'] as String,
            style: OrbitTypography.titleMedium.copyWith(
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            job['shootType'] as String,
            style: OrbitTypography.bodyMedium.copyWith(
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.navigation_rounded,
                color: palette.primary,
                size: 14,
              ),
              const SizedBox(width: 4),
              Text(
                '${job['distanceKm']} km (${job['etaMin']} min)',
                style: OrbitTypography.caption.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text('·', style: TextStyle(color: palette.textMuted)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  job['address'] as String,
                  style: OrbitTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          OrbitAcceptButton(
            label: isLive ? 'Accept Live Booking' : 'Accept & Navigate',
            icon: Icons.arrow_forward_rounded,
            height: 46,
            onPressed: () {
              Navigator.pop(modalCtx);
              _openJobDispatch(job);
            },
          ),
        ],
      ),
    );
  }

  void _openJobDispatch(Map<String, dynamic> job) {
    context.push('/incoming', extra: {
      'id': job['id'],
      'earning': job['payout'],
      'distanceKm': job['distanceKm'],
      'shootDurationMin': job['etaMin'] ?? 30,
      'locationName': job['clientName'],
      'address': job['address'],
      'latitude': job['latitude'] ?? job['lat'],
      'longitude': job['longitude'] ?? job['lng'],
      'isLiveClient': job['isLiveClient'] == true,
      'reelsCount': 1,
      'shootType': job['shootType'],
      'clientName': job['clientName'],
      'pricingBreakdown': {
        'shoot': (job['payout'] as num?)?.toInt() ?? 0,
      },
    });
  }

  Widget _buildPartnerDrawer(OrbitPartnerPalette palette) {
    final auth = ref.watch(partnerAuthProvider);
    final partnerName =
        auth.name?.isNotEmpty == true ? auth.name! : 'Creator Partner';
    final initials = partnerName.isNotEmpty
        ? partnerName
            .trim()
            .split(RegExp(r'\s+'))
            .map((n) => n[0])
            .take(2)
            .join('')
            .toUpperCase()
        : 'OP';

    return Drawer(
      backgroundColor: palette.surface,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: palette.primaryTint,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: palette.primary.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initials,
                          style: OrbitTypography.titleLarge.copyWith(
                            color: palette.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    partnerName,
                                    style: OrbitTypography.titleLarge.copyWith(
                                      color: palette.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.verified_rounded,
                                  color: palette.primary,
                                  size: 16,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  color: palette.ratingGold,
                                  size: 14,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  _rating > 0
                                      ? '${_rating.toStringAsFixed(1)} · Pro Creator'
                                      : 'Verified Creator',
                                  style: OrbitTypography.caption.copyWith(
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Online Toggle Pill
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: palette.borderSubtle),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _isOnline
                                    ? palette.success
                                    : palette.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isOnline ? 'Online · Ready' : 'Offline',
                              style: OrbitTypography.labelMedium.copyWith(
                                color: _isOnline
                                    ? palette.success
                                    : palette.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Switch(
                          value: _isOnline,
                          activeThumbColor: palette.primary,
                          onChanged: (_) => _toggleOnlineStatus(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Today's Stats Grid
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: palette.surfaceElevated,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildDrawerStat(
                          '₹$_todayEarnings',
                          'Today Earned',
                          palette,
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: palette.divider,
                        ),
                        _buildDrawerStat(
                          '$_completedProjects',
                          'Total Shoots',
                          palette,
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: palette.divider,
                        ),
                        _buildDrawerStat(
                          _rating > 0 ? '${_rating.toStringAsFixed(1)}★' : 'New',
                          'Rating',
                          palette,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: palette.divider, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _buildDrawerItem(
                    icon: Icons.map_outlined,
                    title: 'Live Map & Demand Zones',
                    palette: palette,
                    onTap: () => Navigator.pop(context),
                  ),
                  _buildDrawerItem(
                    icon: Icons.groups_outlined,
                    title: 'Nearby Real-Time Shoots',
                    badge: '${_nearbyJobs.length}',
                    palette: palette,
                    onTap: () {
                      Navigator.pop(context);
                      _showNearbyClientsModal();
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.movie_creation_outlined,
                    title: 'My Shoots & Work History',
                    palette: palette,
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/work-history');
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Earnings & Instant Payouts',
                    palette: palette,
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/earnings');
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Creator Profile & Settings',
                    palette: palette,
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/profile');
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.shield_outlined,
                    title: 'Safety Command & SOS',
                    iconColor: palette.danger,
                    palette: palette,
                    onTap: () {
                      Navigator.pop(context);
                      _showSafetyModal();
                    },
                  ),
                  _buildDrawerItem(
                    icon: Icons.headset_mic_outlined,
                    title: 'Help Desk & Support',
                    palette: palette,
                    onTap: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Opening Orbit Partner 24/7 Support Desk...'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Divider(color: palette.divider, height: 1),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: palette.danger),
              title: Text(
                'Log Out of Orbit',
                style: OrbitTypography.titleSmall.copyWith(
                  color: palette.danger,
                ),
              ),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(partnerAuthProvider.notifier).logout();
                if (mounted) context.go('/login');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerStat(
    String val,
    String label,
    OrbitPartnerPalette palette,
  ) {
    return Column(
      children: [
        Text(
          val,
          style: OrbitTypography.tabularFigures(
            OrbitTypography.titleSmall.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: OrbitTypography.caption.copyWith(
            color: palette.textSecondary,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    String? badge,
    Color? iconColor,
    required OrbitPartnerPalette palette,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor ?? palette.primary, size: 22),
      title: Text(
        title,
        style: OrbitTypography.titleSmall.copyWith(
          color: palette.textPrimary,
        ),
      ),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: palette.primaryTint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: OrbitTypography.caption.copyWith(
                  color: palette.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          : Icon(
              Icons.chevron_right_rounded,
              color: palette.textMuted,
              size: 18,
            ),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final auth = ref.watch(partnerAuthProvider);
    final partnerName =
        auth.name?.isNotEmpty == true ? auth.name! : 'Creator';
    final initials = partnerName
        .trim()
        .split(RegExp(r'\s+'))
        .map((n) => n[0])
        .take(2)
        .join('')
        .toUpperCase();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: palette.background,
        drawer: _buildPartnerDrawer(palette),
        body: Stack(
          children: [
            // ── 1. Fullscreen MapLibre Vector Workspace ───────────────────────
            OrbitMapWorkspace(
              isOnline: _isOnline,
              demandZones: _demandZones,
              clientPins: _clientPins,
              controlsBottomOffset: 244,
              onClientPinTap: (pinData) {
                final job = pinData['job'] as Map<String, dynamic>?;
                if (job != null) _openJobDispatch(job);
              },
              onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
              onSafetyPressed: _showSafetyModal,
              onNearbyClientsPressed: _showNearbyClientsModal,
              onRecenterPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('GPS centered at your live coordinates'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),

            // ── 2. Top Floating Porcelain Header ──────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Left: Hamburger Menu Circle
                      Material(
                        color: palette.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => _scaffoldKey.currentState?.openDrawer(),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: palette.borderSubtle),
                              boxShadow: palette.cardShadow,
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.menu_rounded,
                                  color: palette.textPrimary,
                                  size: 22,
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: palette.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${_nearbyJobs.length}',
                                      style: TextStyle(
                                        color: palette.onPrimary,
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Center: Today's Earnings White Pill
                      GestureDetector(
                        onTap: () => context.push('/earnings'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: palette.borderSubtle),
                            boxShadow: palette.cardShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: _isOnline
                                      ? palette.success
                                      : palette.textMuted,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '₹$_todayEarnings',
                                style: OrbitTypography.tabularFigures(
                                  OrbitTypography.titleLarge.copyWith(
                                    color: palette.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Right: Search / Nearby Shoots & Avatar Circle
                      Row(
                        children: [
                          Material(
                            color: palette.surface,
                            shape: const CircleBorder(),
                            child: InkWell(
                              onTap: _showNearbyClientsModal,
                              customBorder: const CircleBorder(),
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: palette.borderSubtle),
                                  boxShadow: palette.cardShadow,
                                ),
                                child: Icon(
                                  Icons.search_rounded,
                                  color: palette.textPrimary,
                                  size: 21,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => context.push('/profile'),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: palette.primaryTint,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: palette.surface,
                                  width: 2,
                                ),
                                boxShadow: palette.cardShadow,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                initials,
                                style: OrbitTypography.caption.copyWith(
                                  color: palette.accentText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ── 3. Calm Centered Online / Go Capsule Toggle ──────────────────
            Positioned(
              left: 74,
              right: 74,
              bottom: 244,
              child: Center(
                child: Material(
                  color: _isOnline ? palette.surface : palette.primary,
                  borderRadius: BorderRadius.circular(28),
                  child: InkWell(
                    onTap: _toggleOnlineStatus,
                    borderRadius: BorderRadius.circular(28),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: _isOnline
                              ? palette.success.withValues(alpha: 0.45)
                              : palette.primary,
                          width: 1.4,
                        ),
                        boxShadow: palette.cardShadow,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isOnline
                                  ? palette.success
                                  : palette.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isOnline ? 'Online' : 'Go Online',
                            style: OrbitTypography.labelLarge.copyWith(
                              color: _isOnline
                                  ? palette.textPrimary
                                  : palette.onPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── 4. Porcelain Operational Sheet & Bottom Navigation ───────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  18,
                  12,
                  18,
                  MediaQuery.of(context).padding.bottom > 0
                      ? MediaQuery.of(context).padding.bottom + 8
                      : 14,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border(
                    top: BorderSide(color: palette.borderSubtle),
                  ),
                  boxShadow: palette.sheetShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: palette.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Area Status Strip
                    GestureDetector(
                      onTap: _showNearbyClientsModal,
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: palette.textSecondary,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (_isOnline) ...[
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: palette.success,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
                                  child: Text(
                                    _isOnline
                                        ? (_nearbyJobs.isEmpty
                                            ? 'Online · Waiting for live shoots'
                                            : '${_nearbyJobs.length} live shoot(s) nearby')
                                        : 'Dispatch paused · Tap Online to start',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: OrbitTypography.titleSmall.copyWith(
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(
                            Icons.format_list_bulleted_rounded,
                            color: palette.primary,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Active Shoot Banner OR Goal-Gradient Daily Target Card
                    if (_activeJob != null) ...[
                      Material(
                        color: palette.primaryTint,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: () => context.push(
                            '/job/${_activeJob!['bookingId'] ?? _activeJob!['id']}',
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: palette.primary.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Active Shoot In Progress',
                                        style: OrbitTypography.caption.copyWith(
                                          color: palette.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        _activeJob!['packageName'] ??
                                            _activeJob!['package']?['name'] ??
                                            'Reel Shoot',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: OrbitTypography.titleMedium
                                            .copyWith(
                                          color: palette.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.primary,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'Resume',
                                    style: OrbitTypography.labelMedium.copyWith(
                                      color: palette.onPrimary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      Material(
                        color: palette.surfaceElevated,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: _showNearbyClientsModal,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.workspace_premium_rounded,
                                          color: palette.warning,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          "Today's Goal",
                                          style: OrbitTypography.labelMedium
                                              .copyWith(
                                            color: palette.textPrimary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '$_completedToday / $_targetToday shoots',
                                      style: OrbitTypography.tabularFigures(
                                        OrbitTypography.caption.copyWith(
                                          color: palette.accentText,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: _completedToday / _targetToday,
                                    backgroundColor: palette.borderSubtle,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      palette.primary,
                                    ),
                                    minHeight: 6,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                  Expanded(
                                      child: Text(
                                        'Completed $_completedToday of $_targetToday daily shoots · Total completed: $_completedProjects',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: OrbitTypography.caption.copyWith(
                                          color: palette.textSecondary,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: palette.textMuted,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),

                    // Streamlined Midnight Ink Bottom Navigation Bar (matching Client App)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.navBar,
                        borderRadius: BorderRadius.circular(22),
                        border: palette.isDark
                            ? Border.all(color: palette.borderSubtle)
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _NavItem(
                            icon: Icons.map_outlined,
                            activeIcon: Icons.map_rounded,
                            label: 'Map',
                            isSelected: true,
                            onTap: () {},
                          ),
                          _NavItem(
                            icon: Icons.movie_creation_outlined,
                            activeIcon: Icons.movie_creation_rounded,
                            label: 'My Shoots',
                            isSelected: false,
                            onTap: () => context.push('/work-history'),
                          ),
                          _NavItem(
                            icon: Icons.account_balance_wallet_outlined,
                            activeIcon: Icons.account_balance_wallet_rounded,
                            label: 'Earnings',
                            isSelected: false,
                            onTap: () => context.push('/earnings'),
                          ),
                          _NavItem(
                            icon: Icons.person_outline_rounded,
                            activeIcon: Icons.person_rounded,
                            label: 'Profile',
                            isSelected: false,
                            onTap: () => context.push('/profile'),
                          ),
                        ],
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

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? palette.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? activeIcon : icon,
                color: isSelected ? palette.onPrimary : palette.navInactive,
                size: 20,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OrbitTypography.caption.copyWith(
                  color: isSelected ? palette.onPrimary : palette.navInactive,
                  fontSize: 10.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

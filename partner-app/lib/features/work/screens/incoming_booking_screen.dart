import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../analytics/analytics_service.dart';
import '../../../core/api_client.dart';
import '../../../core/config/map_config.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../features/map/data/routing_service.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_map_workspace.dart';
import '../../../shared/widgets/orbit_route_timeline.dart';

class IncomingBookingScreen extends StatefulWidget {
  final Map<String, dynamic> dispatch;
  const IncomingBookingScreen({super.key, required this.dispatch});

  @override
  State<IncomingBookingScreen> createState() => _IncomingBookingScreenState();
}

class _IncomingBookingScreenState extends State<IncomingBookingScreen> {
  final ValueNotifier<int> _countdown = ValueNotifier<int>(15);
  Timer? _timer;
  bool _isResponding = false;
  late final DateTime _receivedAt;
  RouteResult? _liveRoute;

  @override
  void initState() {
    super.initState();
    _receivedAt = DateTime.now();
    OrbitMotion.successHaptic();

    final booking =
        widget.dispatch['booking'] as Map<String, dynamic>? ?? widget.dispatch;
    partnerAnalytics.trackRequestReceived(
      bookingId: booking['id']?.toString() ?? 'unknown',
      earning: (booking['earning'] ?? booking['partnerSalary'] ?? 500) as int,
      distanceKm: ((booking['distanceKm'] ?? 1.8) as num).toDouble(),
    );

    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _countdown.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_countdown.value > 0) {
        _countdown.value--;
      } else {
        t.cancel();
        if (mounted) _respond(accept: false);
      }
    });
  }

  Future<void> _respond({required bool accept}) async {
    if (_isResponding) return;
    setState(() => _isResponding = true);
    _timer?.cancel();

    final booking =
        widget.dispatch['booking'] as Map<String, dynamic>? ?? widget.dispatch;
    final bookingId = booking['id']?.toString() ??
        widget.dispatch['bookingId']?.toString() ??
        widget.dispatch['id']?.toString();
    if (bookingId == null) {
      if (mounted) context.go('/work');
      return;
    }

    final responseTimeMs =
        DateTime.now().difference(_receivedAt).inMilliseconds;

    try {
      if (accept) {
        OrbitMotion.successHaptic();
        partnerAnalytics.trackRequestAccepted(
          bookingId: bookingId,
          responseTimeMs: responseTimeMs,
        );
        await partnerApiClient.post('/bookings/$bookingId/accept');
        if (mounted) context.go('/job/$bookingId');
      } else {
        OrbitMotion.lightTap();
        partnerAnalytics.trackRequestRejected(
          bookingId: bookingId,
          reason: 'manual_decline',
        );
        await partnerApiClient.post('/bookings/$bookingId/decline');
        if (mounted) context.go('/work');
      }
    } on DioException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.response?.data['message'] ??
                  'Job no longer available or assigned to another creator.',
            ),
            backgroundColor: OrbitPartnerPalette.of(context).danger,
          ),
        );
        context.go('/work');
      }
    } catch (_) {
      if (mounted) context.go('/work');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final booking =
        widget.dispatch['booking'] as Map<String, dynamic>? ?? widget.dispatch;
    final totalEarning =
        (booking['earning'] ?? booking['partnerSalary'] ?? 0) as num;
    final rawDistance = booking['distanceKm'] as num?;
    final distanceKm = rawDistance?.toDouble();
    final durationMin = (booking['shootDurationMin'] as num?)?.toInt();
    final address =
        booking['address']?.toString() ?? 'Confirmed Shoot Venue';
    final locationName = booking['locationName']?.toString() ?? address;
    final clientName = booking['clientName']?.toString() ??
        booking['user']?['name']?.toString() ??
        'ORBIT Client';
    final shootType = booking['shootType']?.toString() ??
        booking['package']?['name']?.toString() ??
        'Shoot Request';

    final breakdown = booking['pricingBreakdown'] as Map<String, dynamic>?;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          children: [
            // ── Background Live MapLibre Route Preview ──────────────────────
            OrbitMapWorkspace(
              isOnline: true,
              isNavigating: true,
              showVenuePill: true,
              controlsBottomOffset: 380,
              destination: LatLng(
                (booking['latitude'] as num?)?.toDouble() ??
                    (booking['lat'] as num?)?.toDouble() ??
                    MapConfig.defaultLat,
                (booking['longitude'] as num?)?.toDouble() ??
                    (booking['lng'] as num?)?.toDouble() ??
                    MapConfig.defaultLng,
              ),
              destinationAddress: locationName,
              onRouteUpdated: (route) {
                if (mounted) setState(() => _liveRoute = route);
              },
            ),

            // ── Top Quiet Decline Pill & Calm Countdown Badge ──────────────
            SafeArea(
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Material(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(24),
                      child: InkWell(
                        onTap: _isResponding
                            ? null
                            : () => _respond(accept: false),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: palette.borderSubtle),
                            boxShadow: palette.cardShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.close_rounded,
                                color: palette.textSecondary,
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Decline',
                                style: OrbitTypography.labelLarge.copyWith(
                                  color: palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _countdown,
                      builder: (context, val, _) {
                        return Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: val <= 5
                                  ? palette.danger.withValues(alpha: 0.45)
                                  : palette.primary.withValues(alpha: 0.35),
                            ),
                            boxShadow: palette.cardShadow,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                color: val <= 5
                                    ? palette.danger
                                    : palette.accentText,
                                size: 16,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${val}s',
                                style: OrbitTypography.tabularFigures(
                                  OrbitTypography.labelLarge.copyWith(
                                    color: val <= 5
                                        ? palette.danger
                                        : palette.accentText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // ── Bottom Decision-Critical Request Sheet ──────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.of(context).padding.bottom > 0
                      ? MediaQuery.of(context).padding.bottom + 12
                      : 20,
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
                    const SizedBox(height: 14),

                    // Badge & Client Rating Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primaryTint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'New Shoot Request',
                            style: OrbitTypography.caption.copyWith(
                              color: palette.accentText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              color: palette.primary,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              clientName,
                              style: OrbitTypography.labelMedium.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Upfront Payout & ETA Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '₹',
                                    style:
                                        OrbitTypography.headlineSmall.copyWith(
                                      color: palette.success,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$totalEarning',
                                  style: OrbitTypography.tabularFigures(
                                    OrbitTypography.displayMedium.copyWith(
                                      color: palette.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      height: 1.0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Direct UPI payout on completion',
                              style: OrbitTypography.caption.copyWith(
                                color: palette.success,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: palette.borderSubtle),
                          ),
                          child: Text(
                            _liveRoute != null
                                ? '${_liveRoute!.formattedDistance} · ${_liveRoute!.formattedDuration}'
                                : (distanceKm != null && durationMin != null
                                    ? '${distanceKm}km · ~$durationMin min'
                                    : 'Live route'),
                            style: OrbitTypography.labelLarge.copyWith(
                              color: palette.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, color: palette.divider),
                    const SizedBox(height: 14),

                    // Origin -> Venue Timeline
                    OrbitRouteTimeline(
                      originLabel: 'Your Current Location',
                      destinationLabel: '$locationName · $address',
                    ),
                    const SizedBox(height: 12),

                    // Shoot Specs & Payout Breakdown Strip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.videocam_outlined,
                                color: palette.primary,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  shootType,
                                  style: OrbitTypography.labelMedium.copyWith(
                                    color: palette.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (breakdown != null) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Shoot: ₹${breakdown['shoot'] ?? totalEarning}',
                                  style: OrbitTypography.caption.copyWith(
                                    color: palette.textSecondary,
                                  ),
                                ),
                                if (breakdown['distance'] != null)
                                  Text(
                                    'Travel: ₹${breakdown['distance']}',
                                    style: OrbitTypography.caption.copyWith(
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                if (breakdown['surge'] != null &&
                                    (breakdown['surge'] as num) > 0)
                                  Text(
                                    'Surge: +₹${breakdown['surge']}',
                                    style: OrbitTypography.caption.copyWith(
                                      color: palette.success,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Dominant Cobalt Accept Shoot CTA
                    OrbitPrimaryButton(
                      label: 'Accept Shoot',
                      icon: Icons.arrow_forward_rounded,
                      isLoading: _isResponding,
                      height: 54,
                      onPressed: () => _respond(accept: true),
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

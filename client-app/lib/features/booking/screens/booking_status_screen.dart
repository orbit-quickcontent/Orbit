import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_status.dart';
import '../../../shared/widgets/orbit_timeline.dart';
import '../../../shared/widgets/orbit_loading.dart';
import '../../../analytics/analytics_service.dart';

class BookingStatusScreen extends StatefulWidget {
  final String bookingId;
  const BookingStatusScreen({super.key, required this.bookingId});

  @override
  State<BookingStatusScreen> createState() => _BookingStatusScreenState();
}

class _BookingStatusScreenState extends State<BookingStatusScreen> {
  Map<String, dynamic>? _booking;
  bool _isLoading = true;
  int _userRating = 5;
  bool _ratingSubmitted = false;
  Timer? _eventPollingTimer;
  String _lastEventSince = DateTime.now()
      .subtract(const Duration(minutes: 5))
      .toUtc()
      .toIso8601String();

  @override
  void initState() {
    super.initState();
    analytics.trackScreenView('booking_status_screen');
    _loadBooking();
    _startEventPolling();
  }

  @override
  void dispose() {
    _eventPollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadBooking() async {
    try {
      final res = await apiClient.get('/bookings/${widget.bookingId}');
      if (mounted) {
        setState(() {
          _booking = res.data;
          _isLoading = false;
        });

        if (res.data?['status'] == 'DELIVERED') {
          analytics.trackReelDelivered(bookingId: widget.bookingId);
        }
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startEventPolling() {
    _eventPollingTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      try {
        final res = await apiClient.get(
          '/events/poll/booking/${widget.bookingId}',
          params: {'since': _lastEventSince},
        );
        final data = res.data;
        if (data == null) return;

        final serverTime = data['serverTime'] as String?;
        if (serverTime != null) _lastEventSince = serverTime;

        final events = data['events'] as List? ?? [];
        if (events.isNotEmpty) {
          _loadBooking();
        }
      } catch (_) {}
    });
  }

  Future<void> _onDownloadReel() async {
    OrbitMotion.successHaptic();
    analytics.trackReelDownloaded(bookingId: widget.bookingId);
    final rawUrl = _booking?['masterReelUrl']?.toString().trim() ?? '';
    final uri = Uri.tryParse(rawUrl);
    if (uri != null && (uri.isScheme('http') || uri.isScheme('https'))) {
      final launched =
          await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          rawUrl.isEmpty
              ? 'Master reel link is not available yet.'
              : 'Could not open download link: $rawUrl',
        ),
      ),
    );
  }

  Future<void> _submitRating(int rating) async {
    OrbitMotion.successHaptic();
    setState(() {
      _userRating = rating;
      _ratingSubmitted = true;
    });
    analytics.trackRatingSubmitted(bookingId: widget.bookingId, rating: rating);
    try {
      await apiClient.post('/bookings/${widget.bookingId}/rating', data: {
        'rating': rating,
      });
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Thank you for rating your creator!'),
      ),
    );
  }

  void _confirmCancelBooking() {
    OrbitMotion.lightTap();
    final palette = OrbitPalette.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: palette.surface,
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadius.card),
        title: Row(
          children: [
            Icon(LucideIcons.triangleAlert, color: palette.danger, size: 22),
            const SizedBox(width: OrbitSpacing.space8),
            Expanded(
              child: Text(
                'Cancel shoot?',
                style: OrbitTypography.sectionTitle
                    .copyWith(color: palette.textPrimary),
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to cancel this booking? A full refund will be processed to your original payment method.',
          style: OrbitTypography.bodySecondary
              .copyWith(color: palette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Keep booking',
                style: OrbitTypography.bodySemiBold
                    .copyWith(color: palette.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: palette.textOnDark,
              shape: const StadiumBorder(),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _cancelBooking();
            },
            child: Text(
              'Yes, cancel',
              style:
                  OrbitTypography.bodyBold.copyWith(color: palette.textOnDark),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelBooking() async {
    try {
      await apiClient.post('/bookings/${widget.bookingId}/cancel');
    } catch (_) {}

    if (mounted) {
      OrbitMotion.successHaptic();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Shoot cancelled. Refund initiated to your wallet/card.'),
        ),
      );
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    if (_isLoading) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: OrbitTheme.systemUiFor(context),
        child: Scaffold(
          backgroundColor: palette.background,
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(OrbitSpacing.sidePadding),
              child: OrbitLoadingCard(height: 180),
            ),
          ),
        ),
      );
    }

    final status = _booking?['status'] as String? ?? 'PENDING';
    final pkg = _booking?['package'] as Map<String, dynamic>? ?? {};
    final partner = _booking?['partner'] as Map<String, dynamic>? ?? {};
    final partnerUser = partner['user'] as Map<String, dynamic>? ?? {};
    final rawCreatorName =
        partnerUser['name']?.toString() ?? partner['displayName']?.toString();
    final creatorName = OrbitFormat.capitalizeName(rawCreatorName,
        fallback: 'Assigned Creator');

    if (status == 'DELIVERED' || status == 'COMPLETED') {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: OrbitTheme.systemUiFor(context),
        child: Scaffold(
          backgroundColor: palette.background,
          appBar: AppBar(
            backgroundColor: palette.background,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              icon: Icon(LucideIcons.x, size: 20, color: palette.textPrimary),
              onPressed: () => context.go('/home'),
            ),
            title: Text(
              'Reel delivered',
              style: OrbitTypography.sectionTitle
                  .copyWith(color: palette.textPrimary),
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.sidePadding,
                vertical: OrbitSpacing.space12,
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      children: [
                        OrbitCard(
                          padding: const EdgeInsets.all(OrbitSpacing.space24),
                          child: SizedBox(
                            height: 220,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: palette.accent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(LucideIcons.play,
                                      color: palette.onAccent, size: 28),
                                ),
                                const SizedBox(height: OrbitSpacing.space16),
                                Text(
                                  'Tap to preview 9:16 reel',
                                  style: OrbitTypography.bodyBold
                                      .copyWith(color: palette.textPrimary),
                                ),
                                const SizedBox(height: OrbitSpacing.space4),
                                Text(
                                  '1080×1920 · 60 FPS · Master export',
                                  style: OrbitTypography.caption
                                      .copyWith(color: palette.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: OrbitSpacing.space24),
                        Text(
                          'Your reel is ready.',
                          style: OrbitTypography.headline
                              .copyWith(color: palette.textPrimary),
                        ),
                        const SizedBox(height: OrbitSpacing.space4),
                        Text(
                          'Edited with color grading and motion graphics.',
                          style: OrbitTypography.bodySecondary
                              .copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space24),
                        OrbitCard(
                          child: Column(
                            children: [
                              Text(
                                _ratingSubmitted
                                    ? 'Rating submitted'
                                    : 'How was your experience with $creatorName?',
                                style: OrbitTypography.bodyBold
                                    .copyWith(color: palette.textPrimary),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: OrbitSpacing.space12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(5, (index) {
                                  final starNum = index + 1;
                                  final filled = starNum <= _userRating;
                                  return IconButton(
                                    icon: Icon(
                                      LucideIcons.star,
                                      color: filled
                                          ? palette.accent
                                          : palette.textDisabled,
                                      size: 28,
                                    ),
                                    onPressed: () => _submitRating(starNum),
                                  );
                                }),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  OrbitPrimaryButton(
                    label: 'Download reel',
                    icon: LucideIcons.download,
                    onPressed: _onDownloadReel,
                  ),
                  const SizedBox(height: OrbitSpacing.space12),
                  OrbitSecondaryButton(
                    label: 'Back to Home',
                    onPressed: () => context.go('/home'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(LucideIcons.arrowLeft,
                size: 20, color: palette.textPrimary),
            onPressed: () => context.go('/home'),
          ),
          title: Text(
            'Booking status',
            style: OrbitTypography.sectionTitle
                .copyWith(color: palette.textPrimary),
          ),
          actions: [
            if (['PARTNER_ASSIGNED', 'EN_ROUTE'].contains(status))
              IconButton(
                icon: Icon(LucideIcons.mapPin, color: palette.textPrimary),
                onPressed: () => context.push('/tracking/${widget.bookingId}'),
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.sidePadding,
              vertical: OrbitSpacing.space12,
            ),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    children: [
                      OrbitCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    pkg['name'] ?? 'Reel shoot',
                                    style: OrbitTypography.sectionTitle
                                        .copyWith(color: palette.textPrimary),
                                  ),
                                ),
                                const SizedBox(width: OrbitSpacing.space8),
                                OrbitStatusPill.fromStatus(status),
                              ],
                            ),
                            const SizedBox(height: OrbitSpacing.space8),
                            Text(
                              _booking?['address'] ?? 'Confirmed location',
                              style: OrbitTypography.bodySecondary
                                  .copyWith(color: palette.textSecondary),
                            ),
                            if (partner.isNotEmpty) ...[
                              Divider(
                                  color: palette.borderSubtle,
                                  height: OrbitSpacing.space20),
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: palette.navBar,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(LucideIcons.user,
                                        color: palette.textOnDark, size: 18),
                                  ),
                                  const SizedBox(width: OrbitSpacing.space12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          creatorName,
                                          style: OrbitTypography.bodyBold
                                              .copyWith(
                                                  color: palette.textPrimary),
                                        ),
                                        Text(
                                          'Assigned creator',
                                          style: OrbitTypography.caption
                                              .copyWith(
                                                  color: palette.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.space24),
                      Text(
                        'Shoot progression',
                        style: OrbitTypography.sectionTitle
                            .copyWith(color: palette.textPrimary),
                      ),
                      const SizedBox(height: OrbitSpacing.space12),
                      OrbitCard(
                        child: OrbitBookingTimeline(currentStatus: status),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: OrbitSpacing.space12),
                if (['PARTNER_ASSIGNED', 'EN_ROUTE'].contains(status)) ...[
                  OrbitPrimaryButton(
                    label: 'Track creator live',
                    icon: LucideIcons.navigation,
                    onPressed: () =>
                        context.push('/tracking/${widget.bookingId}'),
                  ),
                  const SizedBox(height: OrbitSpacing.space8),
                  OrbitSecondaryButton(
                    label: 'Cancel shoot',
                    icon: LucideIcons.xCircle,
                    textColor: palette.danger,
                    height: OrbitSpacing.minTouchTarget,
                    onPressed: _confirmCancelBooking,
                  ),
                ] else if (['PENDING', 'DISPATCHING', 'CONFIRMED']
                    .contains(status)) ...[
                  OrbitPrimaryButton(
                    label: 'Cancel shoot',
                    icon: LucideIcons.xCircle,
                    onPressed: _confirmCancelBooking,
                  ),
                  const SizedBox(height: OrbitSpacing.space12),
                  OrbitSecondaryButton(
                    label: 'Back to Home',
                    onPressed: () => context.go('/home'),
                  ),
                ] else ...[
                  OrbitSecondaryButton(
                    label: 'Back to Home',
                    onPressed: () => context.go('/home'),
                  ),
                ],
                const SizedBox(height: OrbitSpacing.space8),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

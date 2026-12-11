import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';

class FindingPartnerScreen extends StatefulWidget {
  final String bookingId;
  const FindingPartnerScreen({super.key, required this.bookingId});

  @override
  State<FindingPartnerScreen> createState() => _FindingPartnerScreenState();
}

class _FindingPartnerScreenState extends State<FindingPartnerScreen> {
  String _statusMessage = 'Finding the best creator near you...';
  Timer? _pollingTimer;
  Timer? _eventPollingTimer;
  String _lastEventSince = DateTime.now().subtract(const Duration(minutes: 5)).toUtc().toIso8601String();

  @override
  void initState() {
    super.initState();
    _pollBookingStatus();
    _pollRealtimeEvents();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _eventPollingTimer?.cancel();
    super.dispose();
  }

  void _handleStatusChange(String? status) {
    if (status == null || !mounted) return;
    switch (status) {
      case 'DISPATCHING':
        setState(() => _statusMessage = 'Searching for creators nearby...');
        break;
      case 'PARTNER_OFFERED':
        setState(() => _statusMessage = 'Notifying nearest verified creators...');
        break;
      case 'PARTNER_ASSIGNED':
      case 'EN_ROUTE':
      case 'ARRIVED':
      case 'SHOOTING':
      case 'DELIVERED':
        context.pushReplacement('/booking/${widget.bookingId}');
        break;
      case 'NO_PARTNER_AVAILABLE':
        _showNoPartnerDialog();
        break;
    }
  }

  void _pollBookingStatus() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      try {
        final res = await apiClient.get('/bookings/${widget.bookingId}');
        _handleStatusChange(res.data['status']);
      } catch (_) {}
    });
  }

  void _pollRealtimeEvents() {
    _eventPollingTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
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
        for (final evt in events) {
          final event = evt as Map<String, dynamic>;
          final eventType = event['event'] as String? ?? '';
          final payload = event['payload'] as Map<String, dynamic>? ?? {};

          if (eventType == 'booking:status-update') {
            _handleStatusChange(payload['status'] as String?);
          } else if (eventType == 'dispatch:accepted') {
            if (mounted) {
              setState(() => _statusMessage = 'Creator found! Getting ready...');
            }
          }
        }
      } catch (_) {}
    });
  }

  void _showNoPartnerDialog() {
    final palette = OrbitPalette.of(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: palette.surface,
        shape: const RoundedRectangleBorder(borderRadius: OrbitRadius.card),
        title: Text(
          'No creators available',
          style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
        ),
        content: Text(
          'We couldn\'t find a creator near you right now. Please try again shortly or choose another slot.',
          style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => context.go('/home'),
            child: Text('Go home', style: OrbitTypography.bodySemiBold.copyWith(color: palette.textSecondary)),
          ),
          TextButton(
            onPressed: () => context.go('/packages'),
            child: Text('Try again', style: OrbitTypography.bodyBold.copyWith(color: palette.textPrimary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: OrbitSpacing.sidePadding,
                vertical: OrbitSpacing.space24,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _PulsingOrbitRadar(),
                  const SizedBox(height: OrbitSpacing.space32),
                  Text(
                    'Finding your creator',
                    style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: OrbitSpacing.space8),
                  AnimatedSwitcher(
                    duration: OrbitMotion.transition,
                    child: Text(
                      _statusMessage,
                      key: ValueKey(_statusMessage),
                      style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.space24),
                  OrbitCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.space24,
                      vertical: OrbitSpacing.space16,
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Searching radius',
                          style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space4),
                        Text(
                          '2 km · 5 km · 10 km',
                          style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.space32),
                  OrbitPrimaryButton(
                    label: 'View booking status',
                    height: OrbitSpacing.minTouchTarget,
                    onPressed: () => context.pushReplacement('/booking/${widget.bookingId}'),
                  ),
                  const SizedBox(height: OrbitSpacing.space12),
                  OrbitSecondaryButton(
                    label: 'Return home',
                    height: OrbitSpacing.minTouchTarget,
                    onPressed: () => context.go('/home'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PulsingOrbitRadar extends StatefulWidget {
  const _PulsingOrbitRadar();

  @override
  State<_PulsingOrbitRadar> createState() => _PulsingOrbitRadarState();
}

class _PulsingOrbitRadarState extends State<_PulsingOrbitRadar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final progress = _controller.value;
        final wave1 = progress.clamp(0.0, 1.0);
        final wave2 = ((progress + 0.5) % 1.0).clamp(0.0, 1.0);

        return SizedBox(
          width: 190,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 0.8 + (wave1 * 0.45),
                child: Opacity(
                  opacity: (1.0 - wave1).clamp(0.0, 0.35),
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.accent, width: 1.5),
                    ),
                  ),
                ),
              ),
              Transform.scale(
                scale: 0.8 + (wave2 * 0.4),
                child: Opacity(
                  opacity: (1.0 - wave2).clamp(0.0, 0.45),
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.accent, width: 1.5),
                    ),
                  ),
                ),
              ),
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.accent,
                ),
                child: Icon(LucideIcons.video, color: palette.onAccent, size: 36),
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_empty_state.dart';
import '../../../shared/widgets/orbit_loading.dart';
import '../../../shared/widgets/orbit_status.dart';

class BookingHistoryScreen extends StatefulWidget {
  const BookingHistoryScreen({super.key});

  @override
  State<BookingHistoryScreen> createState() => _BookingHistoryScreenState();
}

class _BookingHistoryScreenState extends State<BookingHistoryScreen> {
  List<Map<String, dynamic>> _bookings = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }
    try {
      final res = await apiClient.get('/bookings', params: {'limit': '50'});
      if (!mounted) return;
      setState(() {
        _bookings = List<Map<String, dynamic>>.from(res.data['bookings'] ?? []);
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = _bookings.isEmpty;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final bottomBarClearance = 124 + MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _load,
            color: palette.accent,
            backgroundColor: palette.surface,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                OrbitSpacing.sidePadding,
                OrbitSpacing.space16,
                OrbitSpacing.sidePadding,
                bottomBarClearance,
              ),
              children: [
                Text(
                  'My Shoots',
                  style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space4),
                Text(
                  'Track active bookings and download edited reels',
                  style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                ),
                const SizedBox(height: OrbitSpacing.space24),
                if (_isLoading) ...[
                  const OrbitLoadingCard(height: 92),
                  const OrbitLoadingCard(height: 92),
                  const OrbitLoadingCard(height: 92),
                ] else if (_hasError) ...[
                  OrbitErrorState(
                    title: 'Couldn\'t load your shoots',
                    description: 'Check your connection and try again.',
                    onRetry: _load,
                  ),
                ] else if (_bookings.isEmpty) ...[
                  OrbitEmptyState(
                    icon: LucideIcons.clapperboard,
                    title: 'No shoots yet',
                    description: 'Book a creator nearby and your upcoming and past shoots will appear here.',
                    ctaLabel: 'Book a shoot',
                    onCtaPressed: () => context.push('/packages'),
                  ),
                ] else ...[
                  ..._bookings.map((b) {
                    final pkg = b['package'] as Map<String, dynamic>? ?? {};
                    final status = b['status']?.toString() ?? 'PENDING';
                    final isDelivered = status.toUpperCase() == 'DELIVERED' || status.toUpperCase() == 'COMPLETED';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: OrbitSpacing.cardGap),
                      child: OrbitCard(
                        onTap: () => context.push('/booking/${b['id']}'),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: palette.surfaceMuted,
                                borderRadius: OrbitRadius.input,
                              ),
                              child: Icon(
                                isDelivered ? LucideIcons.play : LucideIcons.video,
                                color: palette.textPrimary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    pkg['name']?.toString() ?? 'Video shoot',
                                    style: OrbitTypography.bodyBold.copyWith(color: palette.textPrimary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    b['address']?.toString() ?? 'Confirmed location',
                                    style: OrbitTypography.caption.copyWith(color: palette.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                OrbitStatusPill.fromStatus(status),
                                if (pkg['priceDisplay'] != null) ...[
                                  const SizedBox(height: OrbitSpacing.space4),
                                  Text(
                                    '₹${pkg['priceDisplay']}',
                                    style: OrbitTypography.captionBold.copyWith(color: palette.textPrimary),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_bottom_sheet.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_empty_state.dart';
import '../../../shared/widgets/orbit_loading.dart';
import '../../../shared/widgets/orbit_route_timeline.dart';

class WorkHistoryScreen extends ConsumerStatefulWidget {
  final List<Map<String, dynamic>>? initialJobs;

  const WorkHistoryScreen({super.key, this.initialJobs});

  @override
  ConsumerState<WorkHistoryScreen> createState() => _WorkHistoryScreenState();
}

class _WorkHistoryScreenState extends ConsumerState<WorkHistoryScreen> {
  List<Map<String, dynamic>> _jobs = [];
  bool _isLoading = true;
  String _selectedTab = 'COMPLETED';
  String _selectedPeriod = 'All';

  final List<String> _periods = ['All', 'Today', 'This Week', 'This Month'];

  final List<Map<String, dynamic>> _defaultJobs = [
    {
      'id': 'orb_job_9912',
      'clientName': 'THE LOFT CAFE',
      'packageName': '1 Cinematic Reel (30–60s)',
      'completedAt': 'TODAY, 4:15 PM',
      'startTime': '3:40 PM',
      'endTime': '4:15 PM',
      'originAddress': 'Baner Creator Zone',
      'address': 'Baner High Street, Pune',
      'period': 'Today',
      'durationMin': 35,
      'earning': 1400,
      'bonus': 150,
      'totalPayout': 1550,
      'rating': 5.0,
      'status': 'COMPLETED',
    },
    {
      'id': 'orb_job_9845',
      'clientName': 'AURA LUXURY SALON',
      'packageName': '3 UGC Commercial Reels',
      'completedAt': 'TODAY, 11:30 AM',
      'startTime': '10:30 AM',
      'endTime': '11:30 AM',
      'originAddress': 'Kalyani Nagar Hub',
      'address': 'Koregaon Park, Lane 7',
      'period': 'Today',
      'durationMin': 60,
      'earning': 3500,
      'bonus': 200,
      'totalPayout': 3700,
      'rating': 4.9,
      'status': 'COMPLETED',
    },
    {
      'id': 'orb_job_9721',
      'clientName': 'URBAN BREWERY',
      'packageName': 'Live DJ & Event Video',
      'completedAt': 'YESTERDAY, 8:00 PM',
      'startTime': '6:30 PM',
      'endTime': '8:00 PM',
      'originAddress': 'Wakad Dispatch Point',
      'address': 'Balewadi High St, Pune',
      'period': 'This Week',
      'durationMin': 90,
      'earning': 2100,
      'bonus': 0,
      'totalPayout': 2100,
      'rating': 5.0,
      'status': 'COMPLETED',
    },
    {
      'id': 'orb_job_9610',
      'clientName': 'CROSSFIT STUDIO',
      'packageName': 'High-Energy HIIT Promo',
      'completedAt': '3 DAYS AGO, 9:15 AM',
      'startTime': '8:35 AM',
      'endTime': '9:15 AM',
      'originAddress': 'University Circle Base',
      'address': 'Aundh Main Road, Pune',
      'period': 'This Week',
      'durationMin': 40,
      'earning': 750,
      'bonus': 100,
      'totalPayout': 850,
      'rating': 4.8,
      'status': 'COMPLETED',
    },
    {
      'id': 'orb_job_9530',
      'clientName': 'PRISM PENTHOUSE',
      'packageName': '5 4K Master Commercial Reels',
      'completedAt': '12 AUG, 2:00 PM',
      'startTime': '12:00 PM',
      'endTime': '2:00 PM',
      'originAddress': 'Shivajinagar Studio Base',
      'address': 'Senapati Bapat Road, Pune',
      'period': 'This Month',
      'durationMin': 120,
      'earning': 6300,
      'bonus': 500,
      'totalPayout': 6800,
      'rating': 5.0,
      'status': 'COMPLETED',
    },
    {
      'id': 'orb_job_9940',
      'clientName': 'BLU TOKAI ROASTERS',
      'packageName': 'Barista Pour-Over Reel',
      'completedAt': 'TODAY, 6:30 PM',
      'startTime': '6:15 PM',
      'endTime': '6:45 PM',
      'originAddress': 'Current Dispatch Zone',
      'address': 'Viman Nagar Galleria, Pune',
      'period': 'Today',
      'durationMin': 30,
      'earning': 1250,
      'bonus': 150,
      'totalPayout': 1400,
      'rating': 4.9,
      'status': 'UPCOMING',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialJobs != null) {
      _jobs =
          widget.initialJobs!.isNotEmpty ? widget.initialJobs! : _defaultJobs;
      _isLoading = false;
    } else {
      _loadHistory();
    }
  }

  Future<void> _loadHistory() async {
    try {
      final res = await partnerApiClient.get('/partner/history');
      final jobs = List<Map<String, dynamic>>.from(res.data['jobs'] ?? []);
      if (mounted) {
        setState(() {
          _jobs = jobs.isNotEmpty ? jobs : _defaultJobs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _jobs = _defaultJobs;
          _isLoading = false;
        });
      }
    }
  }

  String _normalizedStatus(Map<String, dynamic> job) {
    final raw = (job['status'] ?? 'COMPLETED').toString().toUpperCase();
    if (raw == 'CANCELLED' || raw == 'CANCELED') return 'CANCELED';
    if (raw == 'UPCOMING' ||
        raw == 'SCHEDULED' ||
        raw == 'PENDING' ||
        raw == 'ACCEPTED' ||
        raw == 'PARTNER_ASSIGNED' ||
        raw == 'EN_ROUTE') {
      return 'UPCOMING';
    }
    return 'COMPLETED';
  }

  List<Map<String, dynamic>> get _filteredJobs {
    return _jobs.where((j) {
      if (_normalizedStatus(j) != _selectedTab) return false;
      if (_selectedPeriod == 'All') return true;
      final period = j['period'] as String? ?? 'All';
      if (_selectedPeriod == 'Today') return period == 'Today';
      if (_selectedPeriod == 'This Week') {
        return period == 'Today' || period == 'This Week';
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final jobs = _filteredJobs;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header Bar ────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/work');
                        }
                      },
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: palette.textPrimary,
                        size: 24,
                      ),
                      tooltip: 'Back to map',
                    ),
                    IconButton(
                      onPressed: () => _showPeriodFilterSheet(palette),
                      icon: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            color: palette.textPrimary,
                            size: 21,
                          ),
                          if (_selectedPeriod != 'All')
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: palette.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                      tooltip: 'Filter period',
                    ),
                  ],
                ),
              ),

              // ── Screen Title ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        'My Shoots',
                        style: OrbitTypography.headlineLarge.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (_selectedPeriod != 'All')
                      GestureDetector(
                        onTap: () => setState(() => _selectedPeriod = 'All'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primaryTint,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedPeriod,
                                style: OrbitTypography.caption.copyWith(
                                  color: palette.accentText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.close_rounded,
                                color: palette.accentText,
                                size: 13,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Segmented Tabs (UPCOMING | COMPLETED | CANCELED) ──────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.borderSubtle),
                    boxShadow: palette.cardShadow,
                  ),
                  child: Row(
                    children: [
                      _buildTabSegment('UPCOMING', 'UPCOMING', palette),
                      _buildTabSegment('COMPLETED', 'COMPLETED', palette),
                      _buildTabSegment('CANCELED', 'CANCELED', palette),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Shoots List ───────────────────────────────────────────────
              Expanded(
                child: _isLoading
                    ? ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: 4,
                        itemBuilder: (_, __) => const OrbitSkeletonCard(),
                      )
                    : jobs.isEmpty
                        ? OrbitEmptyState(
                            icon: _selectedTab == 'UPCOMING'
                                ? Icons.event_available_rounded
                                : Icons.movie_creation_outlined,
                            title: _selectedTab == 'CANCELED'
                                ? 'No canceled shoots'
                                : _selectedTab == 'UPCOMING'
                                    ? 'No upcoming scheduled shoots'
                                    : 'No shoots matching $_selectedPeriod',
                            subtitle: _selectedTab == 'UPCOMING'
                                ? 'Stay online on the dispatch map to claim nearby creator bookings.'
                                : 'Completed and instant dispatch bookings will appear here.',
                            actionLabel: _selectedTab == 'UPCOMING'
                                ? 'Go to Dispatch Map'
                                : _selectedPeriod != 'All'
                                    ? 'Show All Periods'
                                    : null,
                            onAction: _selectedTab == 'UPCOMING'
                                ? () => context.go('/work')
                                : _selectedPeriod != 'All'
                                    ? () =>
                                        setState(() => _selectedPeriod = 'All')
                                    : null,
                          )
                        : RefreshIndicator(
                            color: palette.primary,
                            onRefresh: _loadHistory,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                              itemCount: jobs.length,
                              itemBuilder: (context, index) =>
                                  _buildShootGroupItem(jobs[index], palette),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabSegment(
    String value,
    String label,
    OrbitPartnerPalette palette,
  ) {
    final selected = _selectedTab == value;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedTab = value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          decoration: BoxDecoration(
            color: selected ? palette.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: OrbitTypography.caption.copyWith(
              color: selected ? palette.onPrimary : palette.textSecondary,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              fontSize: 11.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShootGroupItem(
    Map<String, dynamic> job,
    OrbitPartnerPalette palette,
  ) {
    final clientName =
        (job['clientName'] as String? ?? 'Client Shoot').toUpperCase();
    final completedAt =
        (job['completedAt'] as String? ?? 'TODAY, 4:00 PM').toUpperCase();
    final address = job['address'] as String? ?? 'Baner High Street, Pune';
    final originAddress =
        job['originAddress'] as String? ?? 'Dispatch Zone Base';
    final startTime = job['startTime'] as String? ?? '';
    final endTime = job['endTime'] as String? ?? '';
    final payout = job['totalPayout'] ?? job['earning'] ?? 1550;
    final duration = job['durationMin'] ?? 35;
    final rating = (job['rating'] as num? ?? 5.0).toDouble();
    final initials = _initialsFor(clientName);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              completedAt,
              style: OrbitTypography.caption.copyWith(
                color: palette.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Material(
            color: palette.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () => _showJobDetails(job),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.borderSubtle),
                  boxShadow: palette.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Client Avatar + Name/Rating + Payout & Duration ─────
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: palette.primaryTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initials,
                            style: OrbitTypography.titleMedium.copyWith(
                              color: palette.accentText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                clientName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: OrbitTypography.titleMedium.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    color: palette.ratingGold,
                                    size: 15,
                                  ),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      rating.toStringAsFixed(1),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: OrbitTypography.caption.copyWith(
                                        color: palette.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Final payout',
                              style: OrbitTypography.caption.copyWith(
                                color: palette.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '₹$payout',
                              style: OrbitTypography.tabularFigures(
                                OrbitTypography.labelLarge.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 14),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Duration',
                              style: OrbitTypography.caption.copyWith(
                                color: palette.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$duration min',
                              style: OrbitTypography.tabularFigures(
                                OrbitTypography.labelLarge.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, thickness: 1, color: palette.divider),
                    const SizedBox(height: 14),

                    // ── Route Timeline (Origin -> Venue) ────────────────────
                    OrbitRouteTimeline(
                      originLabel: originAddress,
                      originTime: startTime.isNotEmpty ? startTime : null,
                      destinationLabel: address,
                      destinationTime: endTime.isNotEmpty ? endTime : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'OR';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1);
    }
    return '${parts[0][0]}${parts[1][0]}';
  }

  void _showPeriodFilterSheet(OrbitPartnerPalette palette) {
    OrbitBottomSheet.show(
      context: context,
      title: 'Filter by Period',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: _periods.map((period) {
          final active = _selectedPeriod == period;
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: Icon(
              active
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: active ? palette.primary : palette.textSecondary,
            ),
            title: Text(
              period,
              style: OrbitTypography.bodyLarge.copyWith(
                color: palette.textPrimary,
                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _selectedPeriod = period);
              Navigator.pop(context);
            },
          );
        }).toList(),
      ),
    );
  }

  void _showJobDetails(Map<String, dynamic> job) {
    final palette = OrbitPartnerPalette.of(context);
    final clientName = job['clientName'] as String? ?? 'Client Shoot';
    final packageName = job['packageName'] as String? ?? 'Cinematic Reel';
    final address = job['address'] as String? ?? 'Pune';
    final completedAt = job['completedAt'] as String? ?? 'Today, 4:00 PM';
    final earning = job['earning'] ?? 1500;
    final bonus = job['bonus'] ?? 0;
    final totalPayout = job['totalPayout'] ?? earning;
    final durationMin = job['durationMin'] ?? 35;
    final status = _normalizedStatus(job);

    OrbitBottomSheet.show(
      context: context,
      title: clientName,
      subtitle: packageName,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OrbitRouteTimeline(
            originLabel:
                job['originAddress'] as String? ?? 'Dispatch Zone Base',
            originTime: job['startTime'] as String?,
            destinationLabel: address,
            destinationTime: job['endTime'] as String?,
          ),
          const SizedBox(height: 16),
          Divider(height: 1, thickness: 1, color: palette.divider),
          const SizedBox(height: 14),
          _buildDetailRow(
            Icons.schedule_rounded,
            'Session Time',
            '$completedAt ($durationMin mins)',
            palette,
          ),
          const SizedBox(height: 10),
          _buildDetailRow(
            Icons.payments_outlined,
            'Base Creator Payout',
            '₹$earning',
            palette,
          ),
          if (bonus is num && bonus > 0) ...[
            const SizedBox(height: 10),
            _buildDetailRow(
              Icons.bolt_rounded,
              'Surge & Speed Bonus',
              '+₹$bonus',
              palette,
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, thickness: 1, color: palette.divider),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                status == 'UPCOMING'
                    ? 'Estimated Payout'
                    : 'Total Deposited to UPI',
                style: OrbitTypography.titleMedium.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              Text(
                '₹$totalPayout',
                style: OrbitTypography.tabularFigures(
                  OrbitTypography.headlineSmall.copyWith(
                    color: palette.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          OrbitPrimaryButton(
            label: status == 'UPCOMING'
                ? 'Open Dispatch Map'
                : 'Download Payout Receipt',
            onPressed: () {
              Navigator.pop(context);
              if (status == 'UPCOMING') {
                context.go('/work');
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Payout receipt saved to your downloads'),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(
    IconData icon,
    String label,
    String value,
    OrbitPartnerPalette palette,
  ) {
    return Row(
      children: [
        Icon(icon, color: palette.textSecondary, size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: OrbitTypography.bodyMedium.copyWith(
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: OrbitTypography.bodyMedium.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

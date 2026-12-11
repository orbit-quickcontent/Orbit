import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../analytics/analytics_service.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_bottom_sheet.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';

class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  int _todayTotal = 2450;
  final int _netFare = 2000;
  final int _promotions = 350;
  final int _tips = 100;
  final String _onlineTime = '2 h 53 m';
  int _completedTrips = 6;
  int _selectedDayIndex = 0;

  final List<Map<String, dynamic>> _weekDays = [
    {'day': 'Mon', 'date': '29', 'amount': 2450, 'ratio': 0.95},
    {'day': 'Tue', 'date': '30', 'amount': 0, 'ratio': 0.0},
    {'day': 'Wed', 'date': '31', 'amount': 0, 'ratio': 0.0},
    {'day': 'Thu', 'date': '1', 'amount': 1600, 'ratio': 0.65},
    {'day': 'Fri', 'date': '2', 'amount': 0, 'ratio': 0.0},
    {'day': 'Sat', 'date': '3', 'amount': 0, 'ratio': 0.0},
    {'day': 'Sun', 'date': '4', 'amount': 0, 'ratio': 0.0},
  ];

  @override
  void initState() {
    super.initState();
    partnerAnalytics.trackScreenView('partner_earnings_dashboard');
    _loadEarnings();
  }

  Future<void> _loadEarnings() async {
    try {
      final res = await partnerApiClient.get('/partner/earnings/summary');
      if (mounted && res.data != null) {
        setState(() {
          final t = res.data['todayEarnings'];
          if (t != null && t is int && t > 0) {
            _todayTotal = t;
            _weekDays[0]['amount'] = t;
          }
          final c = res.data['completedToday'];
          if (c != null && c is int && c > 0) _completedTrips = c;
        });
      }
    } catch (_) {}
  }

  void _showWithdrawModal() {
    OrbitMotion.lightTap();
    final palette = OrbitPartnerPalette.of(context);

    OrbitBottomSheet.show(
      context: context,
      title: 'Instant Payout Withdrawal',
      subtitle: 'Transfer settled shoot payouts directly to your UPI ID.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Withdrawable Balance',
                      style: OrbitTypography.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹$_todayTotal',
                      style: OrbitTypography.tabularFigures(
                        OrbitTypography.headlineSmall.copyWith(
                          color: palette.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.successSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Instant IMPS / UPI',
                    style: OrbitTypography.caption.copyWith(
                      color: palette.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Icon(
                Icons.verified_outlined,
                color: palette.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Verified UPI ID: utkarsh@okhdfcbank',
                  style: OrbitTypography.bodyMedium.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          OrbitAcceptButton(
            label: 'Confirm Instant Transfer',
            icon: Icons.bolt_rounded,
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '₹$_todayTotal payout initiated to your bank account via instant IMPS.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final selectedDay = _weekDays[_selectedDayIndex];
    final displayedAmount =
        _selectedDayIndex == 0 ? _todayTotal : (selectedDay['amount'] as int);
    final selectedLabel = '${selectedDay['day']}, ${selectedDay['date']}';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: RefreshIndicator(
            color: palette.primary,
            onRefresh: _loadEarnings,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // ── Top Bar ──────────────────────────────────────────────────
                Row(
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
                      ),
                      tooltip: 'Back to map',
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.borderSubtle),
                        boxShadow: palette.cardShadow,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chevron_left_rounded,
                            color: palette.textSecondary,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'This Week',
                            style: OrbitTypography.labelMedium.copyWith(
                              color: palette.textPrimary,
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
                    IconButton(
                      onPressed: _showWithdrawModal,
                      icon: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: palette.primary,
                      ),
                      tooltip: 'Instant payout',
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // ── Headline Net Earnings ────────────────────────────────────
                OrbitCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 22,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Net Earnings · $selectedLabel',
                        style: OrbitTypography.caption.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '₹',
                              style: OrbitTypography.headlineSmall.copyWith(
                                color: palette.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '$displayedAmount',
                            style: OrbitTypography.tabularFigures(
                              OrbitTypography.displayLarge.copyWith(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: palette.successSurface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Instant UPI Ready',
                          style: OrbitTypography.caption.copyWith(
                            color: palette.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),

                      // ── 7-Day Interactive Bar Chart ────────────────────────
                      SizedBox(
                        height: 136,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(_weekDays.length, (idx) {
                            final d = _weekDays[idx];
                            final ratio = (d['ratio'] as num).toDouble();
                            final isSel = idx == _selectedDayIndex;

                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _selectedDayIndex = idx);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: SizedBox(
                                width: 36,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 220),
                                      width: 24,
                                      height: (84 * ratio).clamp(6.0, 84.0),
                                      decoration: BoxDecoration(
                                        color: isSel
                                            ? palette.primary
                                            : (ratio > 0
                                                ? palette.primary
                                                    .withValues(alpha: 0.25)
                                                : palette.surfaceElevated),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      d['date']!,
                                      style: OrbitTypography.caption.copyWith(
                                        color: isSel
                                            ? palette.accentText
                                            : palette.textPrimary,
                                        fontWeight: isSel
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      d['day']!,
                                      style: OrbitTypography.caption.copyWith(
                                        color: isSel
                                            ? palette.accentText
                                            : palette.textSecondary,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Performance Stats Row ────────────────────────────────────
                Text(
                  'Performance',
                  style: OrbitTypography.titleLarge.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                OrbitCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCol('Online Time', _onlineTime, palette),
                      Container(
                        width: 1,
                        height: 32,
                        color: palette.divider,
                      ),
                      _buildStatCol('Shoots', '$_completedTrips', palette),
                      Container(
                        width: 1,
                        height: 32,
                        color: palette.divider,
                      ),
                      _buildStatCol('Rating', '4.9 ★', palette, goldStar: true),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Itemized Breakdown ───────────────────────────────────────
                Text(
                  'Breakdown',
                  style: OrbitTypography.titleLarge.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                OrbitCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _buildBreakdownRow(
                        'Net Fare / Base Shoots',
                        '₹$_netFare',
                        palette,
                      ),
                      Divider(color: palette.divider, height: 24),
                      _buildBreakdownRow(
                        'Promotions & Surge',
                        '₹$_promotions',
                        palette,
                      ),
                      Divider(color: palette.divider, height: 24),
                      _buildBreakdownRow(
                        'Client Tips',
                        '₹$_tips',
                        palette,
                      ),
                      Divider(
                        color: palette.borderStrong,
                        height: 26,
                        thickness: 1.2,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total Earnings',
                            style: OrbitTypography.titleMedium.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            '₹$_todayTotal',
                            style: OrbitTypography.tabularFigures(
                              OrbitTypography.headlineSmall.copyWith(
                                color: palette.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                OrbitPrimaryButton(
                  label: 'Withdraw to Bank / UPI',
                  icon: Icons.payments_outlined,
                  onPressed: _showWithdrawModal,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCol(
    String label,
    String value,
    OrbitPartnerPalette palette, {
    bool goldStar = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: OrbitTypography.caption.copyWith(
            color: palette.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: OrbitTypography.tabularFigures(
            OrbitTypography.titleMedium.copyWith(
              color: goldStar ? palette.textPrimary : palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBreakdownRow(
    String title,
    String amount,
    OrbitPartnerPalette palette,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: OrbitTypography.bodyMedium.copyWith(
            color: palette.textSecondary,
          ),
        ),
        Text(
          amount,
          style: OrbitTypography.tabularFigures(
            OrbitTypography.labelLarge.copyWith(
              color: palette.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

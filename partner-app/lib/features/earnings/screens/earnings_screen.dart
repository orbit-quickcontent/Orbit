import 'package:dio/dio.dart';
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
  int _todayTotal = 0;
  int _availableBalance = 0;
  int _totalEarned = 0;
  int _totalWithdrawn = 0;
  int _completedProjects = 0;
  double _rating = 0.0;
  String? _bankAccountId;
  String? _payoutLabel;
  bool _isWithdrawing = false;
  bool _hasError = false;
  int _selectedDayIndex = 6;

  late List<Map<String, dynamic>> _weekDays;

  @override
  void initState() {
    super.initState();
    _weekDays = _buildEmptyWeekDays();
    partnerAnalytics.trackScreenView('partner_earnings_dashboard');
    _loadEarnings();
  }

  List<Map<String, dynamic>> _buildEmptyWeekDays() {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final now = DateTime.now();
    return List.generate(7, (i) {
      final d = now.subtract(Duration(days: 6 - i));
      return {
        'day': names[d.weekday - 1],
        'date': '${d.day}',
        'amount': 0,
        'ratio': 0.0,
      };
    });
  }

  Future<void> _loadEarnings() async {
    try {
      final res = await partnerApiClient.get('/partner/earnings/summary');
      final data = res.data;
      if (mounted && data is Map) {
        final rawWeek = data['weeklyEarnings'] as List?;
        final parsedWeek = _buildEmptyWeekDays();
        if (rawWeek != null && rawWeek.isNotEmpty) {
          int maxAmt = 1;
          for (final item in rawWeek) {
            final amt = (item['amount'] as num?)?.toInt() ?? 0;
            if (amt > maxAmt) maxAmt = amt;
          }
          for (int i = 0; i < rawWeek.length && i < 7; i++) {
            final item = rawWeek[i] as Map;
            final amt = (item['amount'] as num?)?.toInt() ?? 0;
            parsedWeek[i] = {
              'day': item['day']?.toString() ?? parsedWeek[i]['day'],
              'date': item['date']?.toString() ?? parsedWeek[i]['date'],
              'amount': amt,
              'ratio': amt > 0 ? (amt / maxAmt).clamp(0.12, 1.0) : 0.0,
            };
          }
        }

        final bank = data['bankAccount'] as Map?;
        final upi = bank?['upiId']?.toString() ?? '';
        final masked = bank?['maskedAccount']?.toString() ?? '';
        final bankName = bank?['bankName']?.toString() ?? '';

        setState(() {
          _todayTotal = (data['todayEarnings'] as num?)?.toInt() ?? 0;
          _availableBalance = (data['availableBalance'] as num?)?.toInt() ?? 0;
          _totalEarned = (data['totalEarned'] as num?)?.toInt() ?? 0;
          _totalWithdrawn = (data['totalWithdrawn'] as num?)?.toInt() ?? 0;
          _completedProjects =
              (data['completedProjects'] as num?)?.toInt() ?? 0;
          _rating = (data['rating'] as num?)?.toDouble() ?? 0.0;
          _bankAccountId = bank?['id']?.toString();
          _payoutLabel = upi.isNotEmpty
              ? 'UPI: $upi'
              : (masked.isNotEmpty ? '$bankName ($masked)' : null);
          _weekDays = parsedWeek;
          _selectedDayIndex = parsedWeek.length - 1;
          _hasError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _hasError = true);
      }
    }
  }

  Future<void> _submitWithdrawal(BuildContext modalCtx) async {
    if (_isWithdrawing) return;
    if (_bankAccountId == null || _bankAccountId!.isEmpty) {
      Navigator.pop(modalCtx);
      context.push('/profile');
      return;
    }
    if (_availableBalance < 100) {
      Navigator.pop(modalCtx);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Minimum ₹100 available balance required for withdrawal.'),
        ),
      );
      return;
    }

    setState(() => _isWithdrawing = true);
    try {
      final res = await partnerApiClient.post('/wallet/withdraw', data: {
        'amount': _availableBalance,
        'bankAccountId': _bankAccountId,
      });
      if (!mounted) return;
      if (modalCtx.mounted) Navigator.pop(modalCtx);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.data?['message']?.toString() ??
                '₹$_availableBalance withdrawal initiated to $_payoutLabel.',
          ),
        ),
      );
      await _loadEarnings();
    } on DioException catch (e) {
      if (mounted) {
        if (modalCtx.mounted) Navigator.pop(modalCtx);
        final msg = e.response?.data is Map
            ? (e.response?.data['message'] ?? e.response?.data['error'])
                ?.toString()
            : null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(msg ?? 'Withdrawal request failed. Please retry.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isWithdrawing = false);
    }
  }

  void _showWithdrawModal() {
    OrbitMotion.lightTap();
    final palette = OrbitPartnerPalette.of(context);

    OrbitBottomSheet.show(
      context: context,
      title: 'Instant Payout Withdrawal',
      subtitle:
          'Transfer settled shoot payouts directly to your linked payout account.',
      child: Builder(
        builder: (modalCtx) => Column(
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
                        '₹$_availableBalance',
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
                  _bankAccountId != null
                      ? Icons.verified_outlined
                      : Icons.info_outline_rounded,
                  color: palette.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _payoutLabel ??
                        'No Bank or UPI ID linked yet. Add details in Profile.',
                    style: OrbitTypography.bodyMedium.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            OrbitAcceptButton(
              label: _bankAccountId == null
                  ? 'Add Bank / UPI in Profile'
                  : 'Confirm Instant Transfer',
              icon: _bankAccountId == null
                  ? Icons.settings_outlined
                  : Icons.bolt_rounded,
              isLoading: _isWithdrawing,
              onPressed: () => _submitWithdrawal(modalCtx),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    final selectedDay = _weekDays[_selectedDayIndex];
    final displayedAmount = (selectedDay['amount'] as int?) ?? 0;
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
                      _buildStatCol(
                          'Available', '₹$_availableBalance', palette),
                      Container(
                        width: 1,
                        height: 32,
                        color: palette.divider,
                      ),
                      _buildStatCol('Shoots', '$_completedProjects', palette),
                      Container(
                        width: 1,
                        height: 32,
                        color: palette.divider,
                      ),
                      _buildStatCol(
                        'Rating',
                        _rating > 0 ? '${_rating.toStringAsFixed(1)} ★' : 'New',
                        palette,
                        goldStar: _rating > 0,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Wallet & Summary Breakdown ──────────────────────────────
                Text(
                  _hasError ? 'Wallet Summary (Offline)' : 'Wallet Breakdown',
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
                        'Today\'s Earnings',
                        '₹$_todayTotal',
                        palette,
                      ),
                      Divider(color: palette.divider, height: 24),
                      _buildBreakdownRow(
                        'Withdrawable Balance',
                        '₹$_availableBalance',
                        palette,
                      ),
                      Divider(color: palette.divider, height: 24),
                      _buildBreakdownRow(
                        'Total Withdrawn',
                        '₹$_totalWithdrawn',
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
                            'Lifetime Earned',
                            style: OrbitTypography.titleMedium.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            '₹$_totalEarned',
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

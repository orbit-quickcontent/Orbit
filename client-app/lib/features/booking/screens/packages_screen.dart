import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_bottom_sheet.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_loading.dart';
import '../../../shared/widgets/orbit_empty_state.dart';
import '../../../analytics/analytics_service.dart';

class PackagesScreen extends ConsumerStatefulWidget {
  const PackagesScreen({super.key});

  @override
  ConsumerState<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends ConsumerState<PackagesScreen> {
  List<Map<String, dynamic>> _packages = [];
  String? _selectedPackageId;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    analytics.trackScreenView('packages_screen');
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedRaw = prefs.getString('orbit_cached_packages_v1');
      if (cachedRaw != null && cachedRaw.isNotEmpty && mounted) {
        final decoded = jsonDecode(cachedRaw);
        if (decoded is List && decoded.isNotEmpty) {
          final cachedPkgs = List<Map<String, dynamic>>.from(decoded);
          setState(() {
            _packages = cachedPkgs;
            _selectedPackageId ??= cachedPkgs.first['id']?.toString();
            _isLoading = false;
            _hasError = false;
          });
        }
      }
    } catch (_) {}

    if (mounted && _packages.isEmpty) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }
    try {
      final res = await apiClient.get('/packages');
      final pkgs = List<Map<String, dynamic>>.from(res.data ?? []);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('orbit_cached_packages_v1', jsonEncode(pkgs));
      } catch (_) {}
      if (mounted) {
        setState(() {
          _packages = pkgs;
          _selectedPackageId =
              pkgs.isNotEmpty ? pkgs.first['id']?.toString() : null;
          _isLoading = false;
          _hasError = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = _packages.isEmpty;
        });
      }
    }
  }

  void _showScheduleModal() {
    final pkgId = _selectedPackageId ?? 'pkg_standard';
    final selectedPkg = _packages.cast<Map<String, dynamic>?>().firstWhere(
          (p) => p != null && p['id'] == pkgId,
          orElse: () => {'id': pkgId, 'tier': 'STANDARD'},
        );

    bool isAsap = true;
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();

    OrbitBottomSheet.show(
      context: context,
      title: 'When do you need this?',
      child: StatefulBuilder(
        builder: (ctx, setModalState) {
          final palette = OrbitPalette.of(ctx);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select immediate dispatch or reserve a creator for later.',
                style: OrbitTypography.bodySecondary
                    .copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: OrbitSpacing.space16),
              _ScheduleOptionCard(
                icon: LucideIcons.zap,
                title: 'ASAP (Arrive in ~15 mins)',
                subtitle: 'Closest creator will be dispatched right away.',
                isSelected: isAsap,
                onTap: () => setModalState(() => isAsap = true),
              ),
              const SizedBox(height: OrbitSpacing.cardGap),
              _ScheduleOptionCard(
                icon: LucideIcons.calendar,
                title: 'Schedule for later',
                subtitle: !isAsap
                    ? '${selectedDate.day}/${selectedDate.month}/${selectedDate.year} at ${selectedTime.format(ctx)}'
                    : 'Pick a specific date and shoot slot.',
                isSelected: !isAsap,
                onTap: () async {
                  setModalState(() => isAsap = false);
                  final activeTheme = palette.isDark
                      ? OrbitTheme.darkTheme
                      : OrbitTheme.lightTheme;
                  final pickedDate = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                    builder: (dCtx, child) =>
                        Theme(data: activeTheme, child: child!),
                  );
                  if (pickedDate != null && ctx.mounted) {
                    final pickedTime = await showTimePicker(
                      context: ctx,
                      initialTime: const TimeOfDay(hour: 14, minute: 0),
                      builder: (tCtx, child) =>
                          Theme(data: activeTheme, child: child!),
                    );
                    if (pickedTime != null && ctx.mounted) {
                      setModalState(() {
                        selectedDate = pickedDate;
                        selectedTime = pickedTime;
                        isAsap = false;
                      });
                    }
                  }
                },
              ),
              const SizedBox(height: OrbitSpacing.space24),
              OrbitPrimaryButton(
                label: 'Set location & proceed',
                icon: LucideIcons.arrowRight,
                onPressed: () {
                  Navigator.pop(ctx);
                  OrbitMotion.lightTap();
                  analytics.trackBookingStarted(
                    packageId: pkgId,
                    tier: selectedPkg?['tier']?.toString(),
                  );
                  context.push('/location-picker', extra: pkgId);
                },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomBarClearance = 104 + bottomInset;
    final canGoBack =
        GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          leading: canGoBack
              ? IconButton(
                  icon: Icon(LucideIcons.arrowLeft,
                      size: 20, color: palette.textPrimary),
                  onPressed: () {
                    if (GoRouter.maybeOf(context)?.canPop() == true) {
                      context.pop();
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                )
              : null,
          title: Text(
            'Shoot packages',
            style: OrbitTypography.sectionTitle
                .copyWith(color: palette.textPrimary),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // ── Step Indicator ──────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.sidePadding,
                  vertical: OrbitSpacing.space8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: OrbitRadius.pill,
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.space8),
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.surfaceHighlight,
                          borderRadius: OrbitRadius.pill,
                        ),
                      ),
                    ),
                    const SizedBox(width: OrbitSpacing.space8),
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.surfaceHighlight,
                          borderRadius: OrbitRadius.pill,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: _isLoading
                    ? ListView(
                        padding: const EdgeInsets.all(OrbitSpacing.sidePadding),
                        children: const [
                          OrbitLoadingCard(height: 150),
                          OrbitLoadingCard(height: 150),
                          OrbitLoadingCard(height: 150),
                        ],
                      )
                    : _hasError
                        ? SingleChildScrollView(
                            padding:
                                const EdgeInsets.all(OrbitSpacing.sidePadding),
                            child: OrbitErrorState(
                              title: 'Couldn\'t load shoot packages',
                              description:
                                  'Check your connection and try again.',
                              onRetry: _loadPackages,
                            ),
                          )
                        : _packages.isEmpty
                            ? SingleChildScrollView(
                                padding: const EdgeInsets.all(
                                    OrbitSpacing.sidePadding),
                                child: OrbitEmptyState(
                                  icon: LucideIcons.package,
                                  title: 'No packages available',
                                  description:
                                      'Check back shortly for updated packages.',
                                  ctaLabel: 'Retry',
                                  onCtaPressed: _loadPackages,
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.fromLTRB(
                                  OrbitSpacing.sidePadding,
                                  OrbitSpacing.space12,
                                  OrbitSpacing.sidePadding,
                                  OrbitSpacing.space12,
                                ),
                                itemCount: _packages.length,
                                separatorBuilder: (_, __) => const SizedBox(
                                    height: OrbitSpacing.cardGap),
                                itemBuilder: (context, index) {
                                  final pkg = _packages[index];
                                  final isSelected =
                                      pkg['id'] == _selectedPackageId;
                                  final isPopular = pkg['popular'] == true;
                                  final tier = (pkg['tier'] ?? '')
                                      .toString()
                                      .toUpperCase();

                                  String trustBadge =
                                      'Creator arrives in ~15 mins';
                                  IconData trustIcon = LucideIcons.zap;
                                  if (tier.contains('STANDARD')) {
                                    trustBadge =
                                        'Free cancellation up to 30 mins before shoot';
                                    trustIcon = LucideIcons.shieldCheck;
                                  } else if (tier.contains('PREMIUM')) {
                                    trustBadge =
                                        'Satisfaction guarantee on final edit';
                                    trustIcon = LucideIcons.star;
                                  }

                                  return OrbitCard(
                                    onTap: () {
                                      OrbitMotion.selectionChanged();
                                      setState(() => _selectedPackageId =
                                          pkg['id']?.toString());
                                    },
                                    backgroundColor: palette.surface,
                                    border: isSelected
                                        ? Border.all(
                                            color: palette.accent, width: 2)
                                        : (palette.cardBorder != null
                                            ? Border.all(
                                                color: palette.cardBorder!,
                                                width: 1)
                                            : null),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              isSelected
                                                  ? LucideIcons.circleCheck
                                                  : LucideIcons.circle,
                                              color: isSelected
                                                  ? palette.accent
                                                  : palette.textDisabled,
                                              size: 22,
                                            ),
                                            const SizedBox(
                                                width: OrbitSpacing.space12),
                                            Expanded(
                                              child: Text(
                                                pkg['name']?.toString() ?? '',
                                                style: OrbitTypography.cardTitle
                                                    .copyWith(
                                                        color: palette
                                                            .textPrimary),
                                              ),
                                            ),
                                            if (isPopular)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal:
                                                      OrbitSpacing.space12,
                                                  vertical: OrbitSpacing.space4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: palette.accent,
                                                  borderRadius:
                                                      OrbitRadius.pill,
                                                ),
                                                child: Text(
                                                  'Popular',
                                                  style: OrbitTypography
                                                      .captionBold
                                                      .copyWith(
                                                          color:
                                                              palette.onAccent),
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(
                                            height: OrbitSpacing.space12),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline: TextBaseline.alphabetic,
                                          children: [
                                            Text(
                                              '₹${pkg['priceDisplay'] ?? 999}',
                                              style: OrbitTypography.headline
                                                  .copyWith(
                                                      color:
                                                          palette.textPrimary),
                                            ),
                                            const SizedBox(
                                                width: OrbitSpacing.space8),
                                            Expanded(
                                              child: Text(
                                                '· ${pkg['deliveryTime'] ?? 'Same day'}',
                                                style: OrbitTypography
                                                    .captionSemiBold
                                                    .copyWith(
                                                        color: palette
                                                            .textSecondary),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(
                                            height: OrbitSpacing.space4),
                                        Text(
                                          pkg['focus']?.toString() ?? '',
                                          style: OrbitTypography.body.copyWith(
                                              color: palette.textPrimary),
                                        ),
                                        if (pkg['features'] is List) ...[
                                          Divider(
                                              color: palette.borderSubtle,
                                              height: OrbitSpacing.space20),
                                          ...(pkg['features'] as List)
                                              .take(3)
                                              .map(
                                                (f) => Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: OrbitSpacing
                                                              .space8),
                                                  child: Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Padding(
                                                        padding:
                                                            const EdgeInsets
                                                                .only(top: 2),
                                                        child: Icon(
                                                            LucideIcons.check,
                                                            size: 15,
                                                            color: palette
                                                                .textSecondary),
                                                      ),
                                                      const SizedBox(
                                                          width: OrbitSpacing
                                                              .space8),
                                                      Expanded(
                                                        child: Text(
                                                          f.toString(),
                                                          style: OrbitTypography
                                                              .body
                                                              .copyWith(
                                                                  color: palette
                                                                      .textPrimary),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                        ],
                                        const SizedBox(
                                            height: OrbitSpacing.space8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: OrbitSpacing.space12,
                                            vertical: OrbitSpacing.space8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: palette.surfaceMuted,
                                            borderRadius: OrbitRadius.input,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(trustIcon,
                                                  size: 14,
                                                  color: palette.textSecondary),
                                              const SizedBox(
                                                  width: OrbitSpacing.space8),
                                              Flexible(
                                                child: Text(
                                                  trustBadge,
                                                  style: OrbitTypography
                                                      .captionSemiBold
                                                      .copyWith(
                                                          color: palette
                                                              .textSecondary),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
              ),

              Padding(
                padding: EdgeInsets.fromLTRB(
                  OrbitSpacing.sidePadding,
                  OrbitSpacing.space12,
                  OrbitSpacing.sidePadding,
                  bottomBarClearance,
                ),
                child: OrbitPrimaryButton(
                  label: 'Continue to location',
                  icon: LucideIcons.arrowRight,
                  onPressed:
                      _selectedPackageId == null ? null : _showScheduleModal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  const _ScheduleOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Material(
      color: palette.surfaceMuted,
      borderRadius: OrbitRadius.input,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: OrbitRadius.input,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(OrbitSpacing.space16),
          decoration: BoxDecoration(
            borderRadius: OrbitRadius.input,
            border: Border.all(
              color: isSelected ? palette.accent : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected ? palette.accent : palette.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? palette.onAccent : palette.textPrimary,
                  size: 18,
                ),
              ),
              const SizedBox(width: OrbitSpacing.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: OrbitTypography.bodyBold
                          .copyWith(color: palette.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: OrbitTypography.caption
                          .copyWith(color: palette.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(
                isSelected ? LucideIcons.circleCheck : LucideIcons.circle,
                color: isSelected ? palette.accent : palette.textDisabled,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

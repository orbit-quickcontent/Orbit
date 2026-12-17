import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_status.dart';
import '../../../shared/widgets/orbit_loading.dart';
import '../../../shared/widgets/orbit_empty_state.dart';
import '../../../analytics/analytics_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../booking/services/saved_location_store.dart';
import '../widgets/reel_showcase_carousel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  List<Map<String, dynamic>> _recentBookings = [];
  List<Map<String, dynamic>> _packages = [];
  List<SampleReelItem> _showcaseReels = [];
  Map<String, dynamic>? _activeBooking;
  bool _isLoading = true;
  bool _isPackagesLoading = true;
  bool _isShowcaseLoading = true;
  bool _hasError = false;
  bool _hasPackagesError = false;
  String _currentLocation = 'Locating...';
  double? _currentLat;
  double? _currentLng;
  bool _isCustomLocation = false;
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    analytics.trackScreenView('home_screen');
    _hydrateCachedHome();
    _detectLiveLocation();
    _loadData();
  }

  Future<void> _hydrateCachedHome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLocation = await SavedLocationStore.load();
      final cachedPkgs = prefs.getString('orbit_cached_packages_v1');
      final cachedShowcase = prefs.getString('orbit_cached_showcase_v1');

      if (!mounted) return;
      List<Map<String, dynamic>>? pkgs;
      if (cachedPkgs != null && cachedPkgs.isNotEmpty) {
        final decoded = jsonDecode(cachedPkgs);
        if (decoded is List && decoded.isNotEmpty) {
          pkgs = List<Map<String, dynamic>>.from(decoded);
        }
      }

      List<SampleReelItem>? reels;
      if (cachedShowcase != null && cachedShowcase.isNotEmpty) {
        final decoded = jsonDecode(cachedShowcase);
        if (decoded is List && decoded.isNotEmpty) {
          reels = List<Map<String, dynamic>>.from(decoded)
              .map((r) => SampleReelItem.fromJson(r))
              .toList();
        }
      }

      if (savedLocation.hasAddress || pkgs != null || reels != null) {
        setState(() {
          if (savedLocation.hasAddress) {
            _currentLocation = savedLocation.address!;
            _currentLat = savedLocation.latitude;
            _currentLng = savedLocation.longitude;
            _isCustomLocation = savedLocation.isCustom;
          }
          if (pkgs != null && _packages.isEmpty) {
            _packages = pkgs;
            _isPackagesLoading = false;
            _hasPackagesError = false;
          }
          if (reels != null && _showcaseReels.isEmpty) {
            _showcaseReels = reels;
            _isShowcaseLoading = false;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _detectLiveLocation() async {
    try {
      final saved = await SavedLocationStore.load();
      if (_isCustomLocation || saved.isCustom) {
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (mounted && _currentLocation == 'Locating...') {
            setState(() => _currentLocation = 'Select location');
          }
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        if (mounted && _currentLocation == 'Locating...') {
          setState(() => _currentLocation = 'Select location');
        }
        return;
      }

      Position? position = await Geolocator.getLastKnownPosition();
      position ??= await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 4),
      );

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty && mounted) {
        final place = placemarks.first;
        final subLoc =
            place.subLocality?.isNotEmpty == true ? place.subLocality : null;
        final loc = place.locality?.isNotEmpty == true
            ? place.locality
            : place.subAdministrativeArea;
        final admin = place.administrativeArea?.isNotEmpty == true
            ? place.administrativeArea
            : place.country;

        final parts = [
          subLoc ?? loc,
          admin,
        ].where((e) => e != null && e.isNotEmpty).toList();
        final resolvedLabel =
            parts.isNotEmpty ? parts.join(', ') : 'Current location';
        if (_isCustomLocation) return;
        final applied = await SavedLocationStore.saveDetectedIfNotCustom(
          address: resolvedLabel,
          latitude: position.latitude,
          longitude: position.longitude,
        );
        if (applied && mounted && !_isCustomLocation) {
          setState(() {
            _currentLocation = resolvedLabel;
            _currentLat = position!.latitude;
            _currentLng = position.longitude;
          });
        }
      }
    } catch (_) {
      if (mounted && !_isCustomLocation && _currentLocation == 'Locating...') {
        setState(() => _currentLocation = 'Select location');
      }
    }
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = _recentBookings.isEmpty;
        _isPackagesLoading = _packages.isEmpty;
        _isShowcaseLoading = _showcaseReels.isEmpty;
        _hasError = false;
        _hasPackagesError = false;
      });
    }

    await Future.wait([
      () async {
        try {
          final res = await apiClient.get('/bookings', params: {'limit': '5'});
          final bookings = List<Map<String, dynamic>>.from(
            res.data['bookings'] ?? [],
          );
          if (mounted) {
            setState(() {
              _recentBookings = bookings;
              _activeBooking =
                  bookings.cast<Map<String, dynamic>?>().firstWhere(
                        (b) =>
                            b != null &&
                            !['COMPLETED', 'CANCELLED', 'DELIVERED']
                                .contains(b['status']),
                        orElse: () => null,
                      );
              _isLoading = false;
              _hasError = false;
            });
          }
        } catch (_) {
          if (mounted) {
            setState(() {
              _isLoading = false;
              _hasError = _recentBookings.isEmpty;
            });
          }
        }
      }(),
      () async {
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
              _isPackagesLoading = false;
              _hasPackagesError = false;
            });
          }
        } catch (_) {
          if (mounted) {
            setState(() {
              _isPackagesLoading = false;
              _hasPackagesError = _packages.isEmpty;
            });
          }
        }
      }(),
      () async {
        try {
          final res = await apiClient.get('/showcase');
          final rawReels = List<Map<String, dynamic>>.from(
            res.data?['reels'] ?? [],
          );
          try {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString(
              'orbit_cached_showcase_v1',
              jsonEncode(rawReels),
            );
          } catch (_) {}
          if (mounted) {
            setState(() {
              _showcaseReels =
                  rawReels.map((r) => SampleReelItem.fromJson(r)).toList();
              _isShowcaseLoading = false;
            });
          }
        } catch (_) {
          if (mounted) {
            setState(() => _isShowcaseLoading = false);
          }
        }
      }(),
    ]);
  }

  void _onBookShootPressed({String? packageId}) {
    OrbitMotion.lightTap();
    analytics.trackButtonClick('book_shoot_cta', screen: 'home_screen');
    if (packageId != null) {
      if (_currentLat != null && _currentLng != null) {
        context.push(
          '/location-picker',
          extra: {
            'packageId': packageId,
            'initialAddress': _currentLocation,
            'initialLatitude': _currentLat,
            'initialLongitude': _currentLng,
          },
        );
      } else {
        context.push('/location-picker', extra: packageId);
      }
    } else {
      context.push('/packages');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final user = ref.watch(authStateProvider);
    final userInitials = OrbitFormat.initials(user.name, fallback: 'U');
    final reelCategories = _showcaseReels.map((r) => r.category).toSet();
    final packageCategories = _packages
        .map((p) => p['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty)
        .toSet();
    final categories = <String>[
      'All',
      ...reelCategories.isNotEmpty ? reelCategories : packageCategories,
    ];
    final filteredReels = _selectedCategory == 'All'
        ? _showcaseReels
        : _showcaseReels.where((r) => r.category == _selectedCategory).toList();

    final bottomBarClearance = 112 + MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async {
              await Future.wait([_loadData(), _detectLiveLocation()]);
            },
            color: palette.accent,
            backgroundColor: palette.surface,
            child: ListView(
              padding: EdgeInsets.only(
                top: OrbitSpacing.space12,
                bottom: bottomBarClearance,
              ),
              children: [
                // ── 1. Header ─────────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.sidePadding),
                  child: Row(
                    children: [
                      Expanded(
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: OrbitRadius.input,
                          child: InkWell(
                            borderRadius: OrbitRadius.input,
                            onTap: () async {
                              final result = await context.push<Map<String, dynamic>>(
                                '/location-picker',
                                extra: {
                                  'packageId': _packages.isNotEmpty
                                      ? _packages.first['id']?.toString() ?? 'PERSONALIZED'
                                      : 'PERSONALIZED',
                                  'pickerOnly': true,
                                  'initialAddress': _currentLocation,
                                  if (_currentLat != null)
                                    'initialLatitude': _currentLat,
                                  if (_currentLng != null)
                                    'initialLongitude': _currentLng,
                                },
                              );
                              if (result != null && mounted) {
                                final addr = result['address']?.toString().trim();
                                final lat = (result['latitude'] as num?)?.toDouble();
                                final lng = (result['longitude'] as num?)?.toDouble();
                                final isCustom = result['isCustom'] != false;
                                if (addr != null && addr.isNotEmpty) {
                                  setState(() {
                                    _currentLocation = addr;
                                    _currentLat = lat ?? _currentLat;
                                    _currentLng = lng ?? _currentLng;
                                    _isCustomLocation = isCustom;
                                  });
                                  await SavedLocationStore.save(
                                    address: addr,
                                    latitude: lat ?? _currentLat,
                                    longitude: lng ?? _currentLng,
                                    isCustom: isCustom,
                                  );
                                }
                              }
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                  minHeight: OrbitSpacing.minTouchTarget),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: OrbitSpacing.space4),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Shoot at',
                                      style: OrbitTypography.captionSemiBold
                                          .copyWith(
                                        color: palette.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            _currentLocation,
                                            style: OrbitTypography.bodyBold
                                                .copyWith(
                                              color: palette.textPrimary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(
                                            width: OrbitSpacing.space4),
                                        Icon(
                                          LucideIcons.chevronDown,
                                          size: 16,
                                          color: palette.textPrimary,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.space12),
                      _HeaderCircleButton(
                        tooltip: 'Notifications',
                        onTap: () => context.push('/notifications'),
                        backgroundColor: palette.surface,
                        borderColor: palette.cardBorder,
                        child: Icon(
                          LucideIcons.bell,
                          size: 20,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.space8),
                      _HeaderCircleButton(
                        tooltip: 'Profile',
                        onTap: () => context.push('/profile'),
                        backgroundColor: palette.navBar,
                        borderColor: palette.navBarBorder,
                        child: Text(
                          userInitials,
                          style: OrbitTypography.captionBold.copyWith(
                            color: palette.textOnDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: OrbitSpacing.space16),

                // ── 2. Hero Card ──────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.sidePadding),
                  child: RepaintBoundary(
                    child: ClipRRect(
                      borderRadius: OrbitRadius.card,
                      child: SizedBox(
                        height: 360,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/hero_creator.jpg',
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              cacheWidth: 960,
                              filterQuality: FilterQuality.medium,
                              errorBuilder: (_, __, ___) => Container(
                                color: palette.surfaceMuted,
                                child: Center(
                                  child: Icon(
                                    LucideIcons.video,
                                    size: 36,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            // Soft midnight-ink dark fade at the bottom
                            const DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Color(0x6604061B),
                                    Color(0xEB04061B),
                                  ],
                                  stops: [0.35, 0.62, 1.0],
                                ),
                              ),
                            ),
                            Positioned(
                              left: OrbitSpacing.space20,
                              right: OrbitSpacing.space20,
                              bottom: OrbitSpacing.space20,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Create your next reel.',
                                    style: OrbitTypography.headline.copyWith(
                                      color: palette.textOnDark,
                                    ),
                                  ),
                                  const SizedBox(height: OrbitSpacing.space8),
                                  Text(
                                    'Creator arrives in 15 mins · Same-day edit',
                                    style: OrbitTypography.body.copyWith(
                                      color: palette.textOnDarkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: OrbitSpacing.space16),
                                  OrbitPrimaryButton(
                                    label: 'Book a shoot',
                                    height: OrbitSpacing.minTouchTarget,
                                    onPressed: () => _onBookShootPressed(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: OrbitSpacing.sectionGap),

                // ── 3. Scrollable Category Chips ──────────────────────────────
                SizedBox(
                  height: OrbitSpacing.minTouchTarget,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: OrbitSpacing.sidePadding),
                    itemCount: categories.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(width: OrbitSpacing.space8),
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      final isSelected = category == _selectedCategory;
                      return Container(
                        decoration: BoxDecoration(
                          color: isSelected ? palette.accent : palette.surface,
                          borderRadius: OrbitRadius.pill,
                          border: !isSelected && palette.cardBorder != null
                              ? Border.all(color: palette.cardBorder!, width: 1)
                              : null,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () {
                              OrbitMotion.selectionChanged();
                              setState(() => _selectedCategory = category);
                            },
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                  minHeight: OrbitSpacing.minTouchTarget),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.space20),
                                child: Center(
                                  child: Text(
                                    category,
                                    style: (isSelected
                                            ? OrbitTypography.bodyBold
                                            : OrbitTypography.bodySemiBold)
                                        .copyWith(
                                      color: isSelected
                                          ? palette.onAccent
                                          : palette.textPrimary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: OrbitSpacing.sectionGap),

                // ── 4. Recent work ────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.sidePadding),
                  child: Text(
                    'Recent work',
                    style: OrbitTypography.sectionTitle
                        .copyWith(color: palette.textPrimary),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.cardGap),
                OrbitReelShowcaseCarousel(
                  reels: filteredReels,
                  isLoading: _isShowcaseLoading,
                  onBookNow: () => _onBookShootPressed(),
                ),

                const SizedBox(height: OrbitSpacing.sectionGap),

                // ── 5. Shoot packages ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.sidePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Shoot packages',
                              style: OrbitTypography.sectionTitle
                                  .copyWith(color: palette.textPrimary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton(
                            onPressed: () => context.push('/packages'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(
                                  OrbitSpacing.minTouchTarget,
                                  OrbitSpacing.minTouchTarget),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: OrbitSpacing.space12),
                            ),
                            child: Text(
                              'View all',
                              style: OrbitTypography.bodySemiBold
                                  .copyWith(color: palette.textSecondary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.cardGap),
                      if (_isPackagesLoading) ...[
                        const OrbitLoadingCard(height: 140),
                        const SizedBox(height: OrbitSpacing.cardGap),
                        const OrbitLoadingCard(height: 140),
                      ] else if (_hasPackagesError) ...[
                        OrbitErrorState(
                          title: 'Couldn\'t load shoot packages',
                          description: 'Check your connection and try again.',
                          onRetry: _loadData,
                        ),
                      ] else if (_packages.isEmpty) ...[
                        OrbitEmptyState(
                          icon: LucideIcons.package,
                          title: 'No packages available',
                          description: 'Check back soon for creator packages.',
                          ctaLabel: 'Retry',
                          onCtaPressed: _loadData,
                        ),
                      ] else ...[
                        ..._packages.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final pkg = entry.value;
                          final rawPrice = pkg['priceDisplay'] ?? 0;
                          final features = List<String>.from(
                              pkg['features'] as List? ?? const []);
                          return Padding(
                            padding: EdgeInsets.only(
                              bottom: idx < _packages.length - 1
                                  ? OrbitSpacing.cardGap
                                  : 0,
                            ),
                            child: _PackageCard(
                              title: pkg['name']?.toString() ?? 'Shoot Package',
                              price: '₹$rawPrice',
                              subtitle: pkg['focus']?.toString() ??
                                  pkg['deliveryTime']?.toString() ??
                                  '',
                              features: features,
                              onSelect: () => _onBookShootPressed(
                                packageId: pkg['id']?.toString(),
                              ),
                            ),
                          );
                        }),
                      ],

                      if (_activeBooking != null) ...[
                        const SizedBox(height: OrbitSpacing.sectionGap),
                        OrbitCard(
                          onTap: () =>
                              context.push('/booking/${_activeBooking!['id']}'),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: palette.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  LucideIcons.video,
                                  size: 20,
                                  color: palette.onAccent,
                                ),
                              ),
                              const SizedBox(width: OrbitSpacing.space12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Active shoot in progress',
                                      style: OrbitTypography.bodyBold
                                          .copyWith(color: palette.textPrimary),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Tap to track creator and shoot status',
                                      style: OrbitTypography.caption.copyWith(
                                          color: palette.textSecondary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(LucideIcons.chevronRight,
                                  size: 18, color: palette.textSecondary),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: OrbitSpacing.sectionGap),

                      // ── Recent shoots (skeleton / error / empty / loaded) ───
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Recent shoots',
                              style: OrbitTypography.sectionTitle
                                  .copyWith(color: palette.textPrimary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (_recentBookings.isNotEmpty)
                            TextButton(
                              onPressed: () => context.push('/history'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(
                                    OrbitSpacing.minTouchTarget,
                                    OrbitSpacing.minTouchTarget),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.space12),
                              ),
                              child: Text(
                                'History',
                                style: OrbitTypography.bodySemiBold
                                    .copyWith(color: palette.textSecondary),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: OrbitSpacing.cardGap),
                      if (_isLoading) ...[
                        const OrbitLoadingCard(height: 84),
                        const OrbitLoadingCard(height: 84),
                      ] else if (_hasError) ...[
                        OrbitErrorState(
                          title: 'Couldn\'t load recent shoots',
                          description: 'Check your connection and try again.',
                          onRetry: _loadData,
                        ),
                      ] else if (_recentBookings.isEmpty) ...[
                        OrbitEmptyState(
                          icon: LucideIcons.clapperboard,
                          title: 'No past shoots yet',
                          description:
                              'Book a creator nearby for same-day edited reels.',
                          ctaLabel: 'Book a shoot',
                          onCtaPressed: () => _onBookShootPressed(),
                        ),
                      ] else ...[
                        ..._recentBookings.map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(
                                bottom: OrbitSpacing.cardGap),
                            child: OrbitCard(
                              onTap: () => context.push('/booking/${b['id']}'),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: palette.surfaceMuted,
                                      borderRadius: OrbitRadius.input,
                                    ),
                                    child: Icon(
                                      LucideIcons.video,
                                      color: palette.textPrimary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: OrbitSpacing.space12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          b['package']?['name'] ??
                                              'Video shoot',
                                          style: OrbitTypography.bodyBold
                                              .copyWith(
                                                  color: palette.textPrimary),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          b['address'] ?? 'Confirmed location',
                                          style: OrbitTypography.caption
                                              .copyWith(
                                                  color: palette.textSecondary),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: OrbitSpacing.space8),
                                  OrbitStatusPill.fromStatus(
                                      b['status']?.toString() ?? 'PENDING'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color backgroundColor;
  final Color? borderColor;
  final String tooltip;

  const _HeaderCircleButton({
    required this.child,
    required this.onTap,
    required this.backgroundColor,
    required this.tooltip,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: OrbitSpacing.minTouchTarget,
        height: OrbitSpacing.minTouchTarget,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
          border: borderColor != null
              ? Border.all(color: borderColor!, width: 1)
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              OrbitMotion.lightTap();
              onTap();
            },
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  final String title;
  final String price;
  final String subtitle;
  final List<String> features;
  final VoidCallback onSelect;

  const _PackageCard({
    required this.title,
    required this.price,
    required this.subtitle,
    required this.features,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return OrbitCard(
      padding: const EdgeInsets.all(OrbitSpacing.space20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: OrbitTypography.cardTitle
                      .copyWith(color: palette.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: OrbitSpacing.space12),
              Text(
                price,
                style: OrbitTypography.sectionTitle
                    .copyWith(color: palette.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: OrbitSpacing.space4),
          Text(
            subtitle,
            style: OrbitTypography.bodySecondary
                .copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: OrbitSpacing.space16),
          ...features.take(3).map(
                (feature) => Padding(
                  padding: const EdgeInsets.only(bottom: OrbitSpacing.space8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Icon(
                          LucideIcons.check,
                          size: 16,
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(width: OrbitSpacing.space8),
                      Expanded(
                        child: Text(
                          feature,
                          style: OrbitTypography.body
                              .copyWith(color: palette.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: OrbitSpacing.space8),
          OrbitPrimaryButton(
            label: 'Select',
            height: OrbitSpacing.minTouchTarget,
            onPressed: onSelect,
          ),
        ],
      ),
    );
  }
}

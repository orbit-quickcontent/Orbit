import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../services/saved_location_store.dart';

class BookingReviewScreen extends StatelessWidget {
  final Map<String, dynamic> params;
  const BookingReviewScreen({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    final packageId = params['packageId'] as String? ?? 'pkg_standard';
    final latitude = (params['latitude'] as num?)?.toDouble();
    final longitude = (params['longitude'] as num?)?.toDouble();
    final address = (params['address'] as String?) ?? '';
    final initialPackage = params['package'] is Map<String, dynamic>
        ? params['package'] as Map<String, dynamic>
        : null;

    if (latitude == null || longitude == null || address.isEmpty) {
      return _MissingLocationPrompt(packageId: packageId);
    }

    return _ReviewBody(
      packageId: packageId,
      latitude: latitude,
      longitude: longitude,
      address: address,
      initialPackage: initialPackage,
    );
  }
}

class _MissingLocationPrompt extends StatelessWidget {
  final String packageId;
  const _MissingLocationPrompt({required this.packageId});

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        elevation: 0,
        leading: IconButton(
          icon:
              Icon(LucideIcons.arrowLeft, size: 20, color: palette.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Review booking',
          style:
              OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(OrbitSpacing.sidePadding),
        child: Center(
          child: OrbitPrimaryButton(
            label: 'Select shoot location',
            icon: LucideIcons.mapPin,
            onPressed: () =>
                context.pushReplacement('/location-picker', extra: packageId),
          ),
        ),
      ),
    );
  }
}

class _ReviewBody extends StatefulWidget {
  final String packageId;
  final double latitude, longitude;
  final String address;
  final Map<String, dynamic>? initialPackage;
  const _ReviewBody({
    required this.packageId,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.initialPackage,
  });

  @override
  State<_ReviewBody> createState() => _ReviewBodyState();
}

class _ReviewBodyState extends State<_ReviewBody> {
  Map<String, dynamic>? _package;
  late double _latitude;
  late double _longitude;
  late String _address;
  DateTime _selectedDate = DateTime.now();
  String _selectedSlot = 'Immediate (15 min)';
  bool _isCustomTime = false;
  TimeOfDay? _customTimeOfDay;
  bool _isSubmitting = false;

  final List<String> _morningSlots = ['09:00 AM', '10:30 AM', '11:30 AM'];
  final List<String> _afternoonSlots = ['01:00 PM', '02:30 PM', '04:00 PM'];
  final List<String> _eveningSlots = [
    '05:00 PM (Golden Hour)',
    '06:30 PM',
    '08:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    _latitude = widget.latitude;
    _longitude = widget.longitude;
    _address = widget.address;
    _package =
        widget.initialPackage ?? _defaultPackageSummary(widget.packageId);
    _loadPackage();
  }

  Future<void> _editLocation() async {
    OrbitMotion.lightTap();
    final result = await context.push<Map<String, dynamic>>(
      '/location-picker',
      extra: {
        'packageId': widget.packageId,
        'pickerOnly': true,
        'initialAddress': _address,
        'initialLatitude': _latitude,
        'initialLongitude': _longitude,
      },
    );
    if (result != null && mounted) {
      final newLat = (result['latitude'] as num?)?.toDouble() ?? _latitude;
      final newLng = (result['longitude'] as num?)?.toDouble() ?? _longitude;
      final newAddr = result['address']?.toString().trim();
      final resolvedAddr =
          (newAddr != null && newAddr.isNotEmpty) ? newAddr : _address;
      setState(() {
        _latitude = newLat;
        _longitude = newLng;
        _address = resolvedAddr;
      });
      await SavedLocationStore.save(
        address: resolvedAddr,
        latitude: newLat,
        longitude: newLng,
        isCustom: result['isCustom'] != false,
      );
    }
  }

  Map<String, dynamic> _defaultPackageSummary(String packageId) {
    final upper = packageId.toUpperCase();
    if (upper.contains('QUICK')) {
      return {
        'id': packageId,
        'name': 'Quick Reel',
        'tier': 'QUICK',
        'price': 99900,
        'priceDisplay': 999,
        'focus': '1 High-Impact 9:16 Reel',
        'features': [
          '1 Short-form Reel (30-60s)',
          'Basic Color Grading',
          'Trending Audio Sync'
        ],
      };
    }
    if (upper.contains('PRO') || upper.contains('PREMIUM')) {
      return {
        'id': packageId,
        'name': 'Professional',
        'tier': 'PROFESSIONAL',
        'price': 499900,
        'priceDisplay': 4999,
        'focus': '6 Cinematic Reels + Brand Kit',
        'features': [
          '6 Master Reels',
          'Motion Graphics & Text',
          'Sound Design & VO'
        ],
      };
    }
    return {
      'id': packageId,
      'name': 'Personalized',
      'tier': 'PERSONALIZED',
      'price': 199900,
      'priceDisplay': 1999,
      'focus': '3 Polished Reels + B-Roll',
      'features': [
        '3 Short-form Reels',
        'Advanced Color Grading',
        'Motion Captions'
      ],
    };
  }

  Future<void> _loadPackage() async {
    try {
      final res = await apiClient.get('/packages');
      final pkgs = List<Map<String, dynamic>>.from(res.data ?? []);
      final normalized = widget.packageId.toUpperCase();
      final match = pkgs.firstWhere(
        (p) =>
            p['id'] == widget.packageId ||
            p['tier']?.toString().toUpperCase() == normalized ||
            (normalized.contains('QUICK') && p['tier'] == 'QUICK') ||
            (normalized.contains('STANDARD') && p['tier'] == 'PERSONALIZED') ||
            (normalized.contains('PREMIUM') && p['tier'] == 'PROFESSIONAL'),
        orElse: () => pkgs.isNotEmpty ? pkgs.first : <String, dynamic>{},
      );
      if (match.isNotEmpty && mounted) {
        setState(() => _package = match);
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _package ??= _defaultPackageSummary(widget.packageId));
    }
  }

  ThemeData _pickerTheme(OrbitPalette palette) {
    final colorScheme = palette.isDark
        ? ColorScheme.dark(
            primary: palette.accent,
            onPrimary: palette.onAccent,
            surface: palette.surface,
            onSurface: palette.textPrimary,
          )
        : ColorScheme.light(
            primary: palette.accent,
            onPrimary: palette.onAccent,
            surface: palette.surface,
            onSurface: palette.textPrimary,
          );
    return (palette.isDark ? OrbitTheme.darkTheme : OrbitTheme.lightTheme)
        .copyWith(
      colorScheme: colorScheme,
      dialogTheme: DialogThemeData(backgroundColor: palette.surface),
    );
  }

  Future<void> _pickCustomDate() async {
    final palette = OrbitPalette.of(context);
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
      builder: (context, child) =>
          Theme(data: _pickerTheme(palette), child: child!),
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickCustomTime() async {
    final palette = OrbitPalette.of(context);
    final picked = await showTimePicker(
      context: context,
      initialTime: _customTimeOfDay ?? TimeOfDay.now(),
      builder: (context, child) =>
          Theme(data: _pickerTheme(palette), child: child!),
    );

    if (picked != null && mounted) {
      final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
      final minute = picked.minute.toString().padLeft(2, '0');
      final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
      final formattedTime = '$hour:$minute $period (Custom)';

      setState(() {
        _customTimeOfDay = picked;
        _isCustomTime = true;
        _selectedSlot = formattedTime;
      });
    }
  }

  DateTime _getCalculatedBookingDateTime() {
    int hour = 10;
    int minute = 0;

    if (_selectedSlot.startsWith('Immediate')) {
      return DateTime.now().add(const Duration(minutes: 15));
    } else if (_isCustomTime && _customTimeOfDay != null) {
      hour = _customTimeOfDay!.hour;
      minute = _customTimeOfDay!.minute;
    } else {
      final parts = _selectedSlot.split(' ');
      if (parts.isNotEmpty) {
        final timePart = parts[0];
        final isPm = _selectedSlot.contains('PM');
        final timeDigits = timePart.split(':');
        if (timeDigits.length == 2) {
          var h = int.tryParse(timeDigits[0]) ?? 10;
          final m = int.tryParse(timeDigits[1]) ?? 0;
          if (isPm && h < 12) h += 12;
          if (!isPm && h == 12) h = 0;
          hour = h;
          minute = m;
        }
      }
    }

    return DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      hour,
      minute,
    );
  }

  Future<void> _createBooking() async {
    setState(() => _isSubmitting = true);
    OrbitMotion.lightTap();

    final scheduledDateTime = _getCalculatedBookingDateTime();

    try {
      final targetPackageId = _package?['id'] ?? widget.packageId;
      final res = await apiClient.post(
        '/bookings',
        data: {
          'packageId': targetPackageId,
          'latitude': _latitude,
          'longitude': _longitude,
          'address': _address,
          'bookingDate': scheduledDateTime.toUtc().toIso8601String(),
          'timeSlot': _selectedSlot,
        },
      );

      if (!mounted) return;
      final data = res.data;
      final bookingId = (data != null && data['booking'] != null)
          ? data['booking']['id']?.toString()
          : null;

      if (bookingId == null || bookingId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Booking confirmation did not return an ID. Please try again.'),
          ),
        );
        return;
      }

      context.go('/finding-partner', extra: bookingId);
      return;
    } on DioException catch (e) {
      if (mounted) {
        final msg = e.response?.data is Map
            ? (e.response?.data['error'] ?? e.response?.data['message'])
                ?.toString()
            : null;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg ??
                'Failed to create booking. Please check your connection.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Unable to schedule shoot right now. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final isToday = DateUtils.isSameDay(_selectedDate, DateTime.now());
    final isTomorrow = DateUtils.isSameDay(
      _selectedDate,
      DateTime.now().add(const Duration(days: 1)),
    );
    final dateLabel = isToday
        ? 'Today'
        : (isTomorrow
            ? 'Tomorrow'
            : DateFormat('EEEE, d MMM').format(_selectedDate));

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
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Review booking',
            style: OrbitTypography.sectionTitle
                .copyWith(color: palette.textPrimary),
          ),
        ),
        body: _package == null
            ? Center(child: CircularProgressIndicator(color: palette.accent))
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  OrbitSpacing.sidePadding,
                  OrbitSpacing.space12,
                  OrbitSpacing.sidePadding,
                  MediaQuery.paddingOf(context).bottom + OrbitSpacing.space24,
                ),
                children: [
                  // ── Package Summary ────────────────────────────────────────
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: palette.surfaceMuted,
                                borderRadius: OrbitRadius.input,
                              ),
                              child: Icon(LucideIcons.video,
                                  size: 20, color: palette.textPrimary),
                            ),
                            const SizedBox(width: OrbitSpacing.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _package!['name'] ?? 'Video Shoot',
                                    style: OrbitTypography.cardTitle
                                        .copyWith(color: palette.textPrimary),
                                  ),
                                  const SizedBox(height: OrbitSpacing.space4),
                                  Text(
                                    _package!['focus'] ??
                                        'Individual creators, personal events',
                                    style: OrbitTypography.bodySecondary
                                        .copyWith(color: palette.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space12),
                            Text(
                              '₹${_package!['priceDisplay'] ?? 1999}',
                              style: OrbitTypography.sectionTitle
                                  .copyWith(color: palette.textPrimary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.cardGap),

                  // ── Location ───────────────────────────────────────────────
                  OrbitCard(
                    onTap: _editLocation,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Shoot location',
                                style: OrbitTypography.captionSemiBold
                                    .copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: OrbitSpacing.space12,
                                vertical: OrbitSpacing.space4,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surfaceMuted,
                                borderRadius: OrbitRadius.pill,
                                border: Border.all(
                                  color: palette.borderMedium,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(LucideIcons.pencil,
                                      size: 13, color: palette.textPrimary),
                                  const SizedBox(width: OrbitSpacing.space4),
                                  Text(
                                    'Edit',
                                    style: OrbitTypography.captionSemiBold
                                        .copyWith(color: palette.textPrimary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.space8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(LucideIcons.mapPin,
                                  color: palette.textPrimary, size: 18),
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                            Expanded(
                              child: Text(
                                _address,
                                style: OrbitTypography.body
                                    .copyWith(color: palette.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.cardGap),

                  // ── Date Selector ──────────────────────────────────────────
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Select date',
                                style: OrbitTypography.captionSemiBold
                                    .copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                            InkWell(
                              borderRadius: OrbitRadius.pill,
                              onTap: _pickCustomDate,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: OrbitSpacing.space8,
                                  vertical: OrbitSpacing.space4,
                                ),
                                child: Row(
                                  children: [
                                    Icon(LucideIcons.calendar,
                                        size: 14, color: palette.textPrimary),
                                    const SizedBox(width: OrbitSpacing.space4),
                                    Text(
                                      DateFormat('MMM yyyy')
                                          .format(_selectedDate),
                                      style: OrbitTypography.captionBold
                                          .copyWith(color: palette.textPrimary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.space12),
                        SizedBox(
                          height: 82,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: 14,
                            itemBuilder: (context, index) {
                              final date =
                                  DateTime.now().add(Duration(days: index));
                              final isSelected =
                                  DateUtils.isSameDay(date, _selectedDate);
                              final dayName = index == 0
                                  ? 'Today'
                                  : (index == 1
                                      ? 'Tom'
                                      : DateFormat('EEE').format(date));
                              final dayNumber = DateFormat('d').format(date);
                              final monthName = DateFormat('MMM').format(date);

                              final primaryFg = isSelected
                                  ? palette.onAccent
                                  : palette.textPrimary;
                              final secondaryFg = isSelected
                                  ? palette.onAccent
                                  : palette.textSecondary;

                              return Padding(
                                padding: const EdgeInsets.only(
                                    right: OrbitSpacing.space8),
                                child: Material(
                                  color: isSelected
                                      ? palette.accent
                                      : palette.surfaceMuted,
                                  borderRadius: OrbitRadius.input,
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    borderRadius: OrbitRadius.input,
                                    onTap: () {
                                      OrbitMotion.selectionChanged();
                                      setState(() => _selectedDate = date);
                                    },
                                    child: SizedBox(
                                      width: 68,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: OrbitSpacing.space4,
                                          vertical: OrbitSpacing.space8,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                dayName,
                                                style: OrbitTypography
                                                    .captionSemiBold
                                                    .copyWith(
                                                        color: secondaryFg),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                dayNumber,
                                                style: OrbitTypography
                                                    .sectionTitle
                                                    .copyWith(color: primaryFg),
                                              ),
                                              Text(
                                                monthName,
                                                style: OrbitTypography.caption
                                                    .copyWith(
                                                        color: secondaryFg),
                                              ),
                                            ],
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
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.cardGap),

                  // ── Time Slot Scheduler ────────────────────────────────────
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Time slot',
                                style: OrbitTypography.captionSemiBold
                                    .copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                            InkWell(
                              borderRadius: OrbitRadius.pill,
                              onTap: _pickCustomTime,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: OrbitSpacing.space8,
                                  vertical: OrbitSpacing.space4,
                                ),
                                child: Row(
                                  children: [
                                    Icon(LucideIcons.clock,
                                        size: 14, color: palette.textPrimary),
                                    const SizedBox(width: OrbitSpacing.space4),
                                    Text(
                                      'Custom time',
                                      style: OrbitTypography.captionBold
                                          .copyWith(color: palette.textPrimary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: OrbitSpacing.space12),
                        if (isToday) ...[
                          _buildTimeChip(
                              palette,
                              'Immediate (Arrives in 15 min)',
                              'Immediate (15 min)'),
                          const SizedBox(height: OrbitSpacing.space12),
                        ],
                        Text(
                          'Morning',
                          style: OrbitTypography.captionSemiBold
                              .copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space8),
                        Wrap(
                          spacing: OrbitSpacing.space8,
                          runSpacing: OrbitSpacing.space8,
                          children: _morningSlots
                              .map(
                                  (slot) => _buildTimeChip(palette, slot, slot))
                              .toList(),
                        ),
                        const SizedBox(height: OrbitSpacing.space12),
                        Text(
                          'Afternoon',
                          style: OrbitTypography.captionSemiBold
                              .copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space8),
                        Wrap(
                          spacing: OrbitSpacing.space8,
                          runSpacing: OrbitSpacing.space8,
                          children: _afternoonSlots
                              .map(
                                  (slot) => _buildTimeChip(palette, slot, slot))
                              .toList(),
                        ),
                        const SizedBox(height: OrbitSpacing.space12),
                        Text(
                          'Evening & Golden Hour',
                          style: OrbitTypography.captionSemiBold
                              .copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space8),
                        Wrap(
                          spacing: OrbitSpacing.space8,
                          runSpacing: OrbitSpacing.space8,
                          children: _eveningSlots
                              .map(
                                  (slot) => _buildTimeChip(palette, slot, slot))
                              .toList(),
                        ),
                        if (_isCustomTime) ...[
                          const SizedBox(height: OrbitSpacing.space12),
                          Text(
                            'Custom time',
                            style: OrbitTypography.captionSemiBold
                                .copyWith(color: palette.textSecondary),
                          ),
                          const SizedBox(height: OrbitSpacing.space8),
                          _buildTimeChip(palette, _selectedSlot, _selectedSlot),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.cardGap),

                  // ── Schedule Summary Banner ────────────────────────────────
                  OrbitCard(
                    backgroundColor: palette.surfaceMuted,
                    border: palette.cardBorder != null
                        ? Border.all(color: palette.cardBorder!)
                        : null,
                    padding: const EdgeInsets.symmetric(
                      horizontal: OrbitSpacing.space16,
                      vertical: OrbitSpacing.space16,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: OrbitRadius.input,
                          ),
                          child: Icon(LucideIcons.calendarCheck,
                              color: palette.onAccent, size: 20),
                        ),
                        const SizedBox(width: OrbitSpacing.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Shoot scheduled for',
                                style: OrbitTypography.captionSemiBold
                                    .copyWith(color: palette.textSecondary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$dateLabel · $_selectedSlot',
                                style: OrbitTypography.bodyBold
                                    .copyWith(color: palette.textPrimary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.cardGap),

                  // ── Price Breakdown ────────────────────────────────────────
                  OrbitCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Price breakdown',
                          style: OrbitTypography.captionSemiBold
                              .copyWith(color: palette.textSecondary),
                        ),
                        const SizedBox(height: OrbitSpacing.space12),
                        _PriceRow(
                            label: 'Package fee',
                            value: '₹${_package!['priceDisplay'] ?? 1999}'),
                        const _PriceRow(
                            label: 'Platform fee', value: 'Included'),
                        const _PriceRow(
                            label: 'Editing & delivery', value: 'Included'),
                        Divider(
                            color: palette.borderSubtle,
                            height: OrbitSpacing.space20),
                        _PriceRow(
                          label: 'Total',
                          value: '₹${_package!['priceDisplay'] ?? 1999}',
                          isBold: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: OrbitSpacing.space24),

                  // ── Primary Action Button ──────────────────────────────────
                  OrbitPrimaryButton(
                    label: 'Confirm & schedule shoot',
                    onPressed: _isSubmitting ? null : _createBooking,
                    isLoading: _isSubmitting,
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildTimeChip(OrbitPalette palette, String label, String value) {
    final isSelected = _selectedSlot == value;
    return Material(
      color: isSelected ? palette.accent : palette.surfaceMuted,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () {
          OrbitMotion.selectionChanged();
          setState(() {
            _selectedSlot = value;
            if (!value.contains('(Custom)')) {
              _isCustomTime = false;
            }
          });
        },
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: OrbitSpacing.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.space16,
              vertical: OrbitSpacing.space12,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (isSelected
                            ? OrbitTypography.bodyBold
                            : OrbitTypography.bodySemiBold)
                        .copyWith(
                      color:
                          isSelected ? palette.onAccent : palette.textPrimary,
                    ),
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

class _PriceRow extends StatelessWidget {
  final String label, value;
  final bool isBold;
  const _PriceRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: OrbitSpacing.space4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (isBold
                      ? OrbitTypography.bodyBold
                      : OrbitTypography.bodySecondary)
                  .copyWith(
                color: isBold ? palette.textPrimary : palette.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: OrbitSpacing.space8),
          Text(
            value,
            style: (isBold ? OrbitTypography.bodyBold : OrbitTypography.body)
                .copyWith(
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:http/http.dart' as http;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../services/saved_location_store.dart';

class _PlaceSuggestion {
  final String displayName;
  final double lat;
  final double lon;

  const _PlaceSuggestion({
    required this.displayName,
    required this.lat,
    required this.lon,
  });
}

class LocationPickerScreen extends StatefulWidget {
  final String packageId;
  final bool pickerOnly;
  final String? initialAddress;
  final double? initialLatitude;
  final double? initialLongitude;
  @visibleForTesting
  final Widget? previewMapBackdrop;

  const LocationPickerScreen({
    super.key,
    required this.packageId,
    this.pickerOnly = false,
    this.initialAddress,
    this.initialLatitude,
    this.initialLongitude,
    this.previewMapBackdrop,
  });

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  MapLibreMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  Timer? _searchDebounce;

  late LatLng _selectedLocation;
  bool _hasLocation = false;
  String _address = '';
  bool _isLocating = true;
  bool _isSearching = false;
  bool _hasNoResults = false;
  bool _isCustomAddress = false;
  List<_PlaceSuggestion> _suggestions = [];
  Symbol? _marker;

  @override
  void initState() {
    super.initState();
    if (widget.initialLatitude != null && widget.initialLongitude != null) {
      _selectedLocation =
          LatLng(widget.initialLatitude!, widget.initialLongitude!);
      _hasLocation = true;
      _address = widget.initialAddress ?? '';
      _isCustomAddress = _address.trim().isNotEmpty;
      _isLocating = false;
      if (_address.trim().isEmpty) {
        _reverseGeocode(_selectedLocation);
      }
    } else {
      _selectedLocation = const LatLng(20.5937, 78.9629);
      if (widget.initialAddress != null &&
          widget.initialAddress!.isNotEmpty &&
          widget.initialAddress != 'Locating...' &&
          widget.initialAddress != 'Select location') {
        _address = widget.initialAddress!;
      }
      _initLocation();
    }
  }

  Future<void> _initLocation() async {
    final saved = await SavedLocationStore.load();
    if (!mounted) return;
    if (saved.isCustom && saved.hasCoordinates) {
      setState(() {
        _selectedLocation = LatLng(saved.latitude!, saved.longitude!);
        _hasLocation = true;
        if (saved.hasAddress) {
          _address = saved.address!;
        }
        _isCustomAddress = true;
        _isLocating = false;
      });
      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_selectedLocation, 15),
      );
      await _updateMarker(_selectedLocation);
      if (_address.trim().isEmpty) {
        await _reverseGeocode(_selectedLocation);
      }
      return;
    }
    await _getCurrentLocation();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    if (mounted) setState(() => _isLocating = true);
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }

      Position? position = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: true,
      );

      position ??= await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 5),
        forceAndroidLocationManager: true,
      );

      if (!mounted) return;
      setState(() {
        _selectedLocation = LatLng(position!.latitude, position.longitude);
        _hasLocation = true;
        _isCustomAddress = false;
        _isLocating = false;
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(_selectedLocation, 15),
      );
      await _updateMarker(_selectedLocation);
      await _reverseGeocode(_selectedLocation);
    } catch (_) {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _updateMarker(LatLng position) async {
    if (_mapController == null) return;
    if (_marker != null) {
      await _mapController!.removeSymbol(_marker!);
    }
    _marker = await _mapController!.addSymbol(SymbolOptions(
      geometry: position,
      iconImage: 'marker',
      iconSize: 1.5,
      iconColor: '#FF7100',
    ));
  }

  Future<void> _reverseGeocode(LatLng position) async {
    try {
      final nominatimRes = await http
          .get(
            Uri.parse(
              'https://nominatim.openstreetmap.org/reverse?lat=${position.latitude}&lon=${position.longitude}&format=json',
            ),
            headers: {'User-Agent': 'ORBIT-App/1.0'},
          )
          .timeout(const Duration(seconds: 5));
      if (nominatimRes.statusCode == 200 && mounted) {
        final data = jsonDecode(nominatimRes.body);
        setState(() => _address = data['display_name'] ?? '');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _address =
            '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}');
      }
    }
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    final trimmed = query.trim();
    if (trimmed.length < 3) {
      setState(() {
        _suggestions = [];
        _hasNoResults = false;
        _isSearching = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _hasNoResults = false;
    });
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      _executePlaceSearch(trimmed);
    });
  }

  Future<void> _executePlaceSearch(String trimmed) async {
    if (trimmed.length < 3) return;
    if (mounted && !_isSearching) {
      setState(() {
        _isSearching = true;
        _hasNoResults = false;
      });
    }
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': trimmed,
        'format': 'json',
        'limit': '5',
      });
      final res = await http
          .get(uri, headers: {'User-Agent': 'ORBIT-App/1.0'})
          .timeout(const Duration(seconds: 5));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final rawList = jsonDecode(res.body) as List<dynamic>;
        final parsed = rawList
            .map((item) => _PlaceSuggestion(
                  displayName: item['display_name']?.toString() ?? '',
                  lat: double.tryParse(item['lat']?.toString() ?? '') ?? 0,
                  lon: double.tryParse(item['lon']?.toString() ?? '') ?? 0,
                ))
            .where((p) => p.displayName.isNotEmpty && p.lat != 0 && p.lon != 0)
            .toList();
        setState(() {
          _suggestions = parsed;
          _hasNoResults = parsed.isEmpty;
          _isSearching = false;
        });
      } else {
        setState(() => _isSearching = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _selectSuggestion(_PlaceSuggestion suggestion) async {
    _searchFocus.unfocus();
    final target = LatLng(suggestion.lat, suggestion.lon);
    setState(() {
      _selectedLocation = target;
      _hasLocation = true;
      _address = suggestion.displayName;
      _isCustomAddress = true;
      _suggestions = [];
      _hasNoResults = false;
      _searchController.text = suggestion.displayName;
    });
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(target, 16),
    );
    await _updateMarker(target);
  }

  Future<void> _openEditAddressSheet() async {
    OrbitMotion.lightTap();
    _searchFocus.unfocus();
    final palette = OrbitPalette.of(context);

    final updated = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(OrbitRadius.r20)),
      ),
      builder: (_) => _EditLocationSheet(initialAddress: _address),
    );

    if (updated != null && updated.isNotEmpty && mounted) {
      setState(() {
        _address = updated;
        _hasLocation = true;
        _isCustomAddress = true;
      });
    }
  }

  void _onMapClick(math.Point<double> point, LatLng coordinates) async {
    _searchFocus.unfocus();
    setState(() {
      _selectedLocation = coordinates;
      _hasLocation = true;
      _isCustomAddress = true;
      _address = 'Updating address...';
      _suggestions = [];
      _hasNoResults = false;
    });
    await _updateMarker(coordinates);
    await _reverseGeocode(coordinates);
  }

  void _confirmLocation() {
    OrbitMotion.lightTap();
    final confirmedAddress =
        _address.isNotEmpty && !_address.startsWith('Updating')
            ? _address
            : '${_selectedLocation.latitude.toStringAsFixed(4)}, ${_selectedLocation.longitude.toStringAsFixed(4)}';

    SavedLocationStore.save(
      address: confirmedAddress,
      latitude: _selectedLocation.latitude,
      longitude: _selectedLocation.longitude,
      isCustom: _isCustomAddress,
    );

    final payload = {
      'packageId': widget.packageId,
      'latitude': _selectedLocation.latitude,
      'longitude': _selectedLocation.longitude,
      'address': confirmedAddress,
      'isCustom': _isCustomAddress,
    };

    if (widget.pickerOnly) {
      context.pop(payload);
    } else {
      context.push('/review', extra: payload);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          children: [
            if (widget.previewMapBackdrop != null)
              SizedBox.expand(child: widget.previewMapBackdrop!)
            else
              MapLibreMap(
                key: ValueKey('loc_map_${palette.isDark}'),
                styleString: palette.isDark
                    ? 'https://tiles.openfreemap.org/styles/dark'
                    : 'https://tiles.openfreemap.org/styles/liberty',
                initialCameraPosition:
                    CameraPosition(target: _selectedLocation, zoom: 14),
                onMapCreated: (controller) {
                  _mapController = controller;
                  if (!_isLocating) {
                    _updateMarker(_selectedLocation);
                  }
                },
                onMapClick: _onMapClick,
                myLocationEnabled: true,
                myLocationTrackingMode: MyLocationTrackingMode.none,
              ),

            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.sidePadding,
                  vertical: OrbitSpacing.space12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: OrbitSpacing.minTouchTarget,
                          height: OrbitSpacing.minTouchTarget,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.surface,
                            border: palette.cardBorder != null
                                ? Border.all(
                                    color: palette.cardBorder!, width: 1)
                                : null,
                            boxShadow: palette.cardShadow,
                          ),
                          child: Material(
                            color: Colors.transparent,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => context.pop(),
                              child: Icon(LucideIcons.arrowLeft,
                                  size: 20, color: palette.textPrimary),
                            ),
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.space12),
                        Expanded(
                          child: Container(
                            height: OrbitSpacing.minTouchTarget,
                            padding: const EdgeInsets.symmetric(
                                horizontal: OrbitSpacing.space12),
                            decoration: BoxDecoration(
                              color: palette.surface,
                              borderRadius: OrbitRadius.pill,
                              border: palette.cardBorder != null
                                  ? Border.all(
                                      color: palette.cardBorder!, width: 1)
                                  : null,
                              boxShadow: palette.cardShadow,
                            ),
                            child: Row(
                              children: [
                                Icon(LucideIcons.search,
                                    size: 18, color: palette.textSecondary),
                                const SizedBox(width: OrbitSpacing.space8),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    focusNode: _searchFocus,
                                    textInputAction: TextInputAction.search,
                                    onChanged: _onSearchChanged,
                                    onSubmitted: (val) =>
                                        _executePlaceSearch(val.trim()),
                                    style: OrbitTypography.body.copyWith(
                                        color: palette.textPrimary),
                                    decoration: InputDecoration(
                                      hintText: 'Search area or tap map...',
                                      hintStyle: OrbitTypography.bodySecondary
                                          .copyWith(
                                              color: palette.textSecondary),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                if (_isSearching)
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: palette.accent,
                                    ),
                                  )
                                else if (_searchController.text.isNotEmpty)
                                  IconButton(
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                    padding: EdgeInsets.zero,
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() {
                                        _suggestions = [];
                                        _hasNoResults = false;
                                      });
                                    },
                                    icon: Icon(LucideIcons.x,
                                        size: 16,
                                        color: palette.textSecondary),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_suggestions.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: OrbitSpacing.space8),
                        constraints: const BoxConstraints(maxHeight: 220),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: OrbitRadius.card,
                          border: palette.cardBorder != null
                              ? Border.all(
                                  color: palette.cardBorder!, width: 1)
                              : null,
                          boxShadow: palette.cardShadow,
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(
                              vertical: OrbitSpacing.space4),
                          itemCount: _suggestions.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: palette.borderSubtle,
                          ),
                          itemBuilder: (ctx, i) {
                            final item = _suggestions[i];
                            return ListTile(
                              dense: true,
                              leading: Icon(LucideIcons.mapPin,
                                  size: 16, color: palette.accent),
                              title: Text(
                                item.displayName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: OrbitTypography.bodySecondary
                                    .copyWith(color: palette.textPrimary),
                              ),
                              onTap: () => _selectSuggestion(item),
                            );
                          },
                        ),
                      )
                    else if (_hasNoResults && !_isSearching)
                      Container(
                        margin: const EdgeInsets.only(top: OrbitSpacing.space8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: OrbitSpacing.space16,
                          vertical: OrbitSpacing.space12,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: OrbitRadius.card,
                          border: palette.cardBorder != null
                              ? Border.all(
                                  color: palette.cardBorder!, width: 1)
                              : null,
                          boxShadow: palette.cardShadow,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'No places found. Tap Edit below to enter an address.',
                                style: OrbitTypography.caption
                                    .copyWith(color: palette.textSecondary),
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space8),
                            TextButton(
                              onPressed: _openEditAddressSheet,
                              child: Text(
                                'Edit',
                                style: OrbitTypography.captionBold
                                    .copyWith(color: palette.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  OrbitSpacing.sidePadding,
                  OrbitSpacing.space20,
                  OrbitSpacing.sidePadding,
                  MediaQuery.paddingOf(context).bottom + OrbitSpacing.space20,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(OrbitRadius.r20)),
                  border: palette.isDark
                      ? Border(
                          top: BorderSide(
                              color: palette.borderSubtle, width: 1))
                      : null,
                  boxShadow: palette.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Material(
                      color: Colors.transparent,
                      borderRadius: OrbitRadius.input,
                      child: InkWell(
                        borderRadius: OrbitRadius.input,
                        onTap: _openEditAddressSheet,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: OrbitSpacing.space4),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: palette.accent,
                                ),
                                child: Icon(LucideIcons.mapPin,
                                    color: palette.onAccent, size: 18),
                              ),
                              const SizedBox(width: OrbitSpacing.space12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Selected location',
                                      style: OrbitTypography.captionSemiBold
                                          .copyWith(
                                              color: palette.textSecondary),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _address.isEmpty
                                          ? 'Tap the map or search above'
                                          : _address,
                                      style: OrbitTypography.body.copyWith(
                                          color: palette.textPrimary),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: OrbitSpacing.space8),
                              Container(
                                constraints: const BoxConstraints(
                                  minHeight: 40,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: OrbitSpacing.space12,
                                  vertical: OrbitSpacing.space8,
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
                                        size: 14, color: palette.textPrimary),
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
                        ),
                      ),
                    ),
                    const SizedBox(height: OrbitSpacing.space16),
                    Row(
                      children: [
                        Expanded(
                          child: OrbitSecondaryButton(
                            label: _isLocating ? 'Locating...' : 'Locate me',
                            icon: LucideIcons.locateFixed,
                            height: OrbitSpacing.minTouchTarget,
                            onPressed:
                                _isLocating ? null : _getCurrentLocation,
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.space12),
                        Expanded(
                          child: OrbitPrimaryButton(
                            label: widget.pickerOnly
                                ? 'Save location'
                                : 'Proceed',
                            height: OrbitSpacing.minTouchTarget,
                            onPressed: _hasLocation ? _confirmLocation : null,
                          ),
                        ),
                      ],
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

class _EditLocationSheet extends StatefulWidget {
  final String initialAddress;

  const _EditLocationSheet({required this.initialAddress});

  @override
  State<_EditLocationSheet> createState() => _EditLocationSheetState();
}

class _EditLocationSheetState extends State<_EditLocationSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialAddress);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _controller.text.trim();
    if (trimmed.isNotEmpty) {
      Navigator.of(context).pop(trimmed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        OrbitSpacing.sidePadding,
        OrbitSpacing.space20,
        OrbitSpacing.sidePadding,
        MediaQuery.viewInsetsOf(context).bottom + OrbitSpacing.space20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Edit shoot location',
            style: OrbitTypography.sectionTitle
                .copyWith(color: palette.textPrimary),
          ),
          const SizedBox(height: OrbitSpacing.space8),
          Text(
            'Add studio name, floor, landmark, or custom address details',
            style:
                OrbitTypography.caption.copyWith(color: palette.textSecondary),
          ),
          const SizedBox(height: OrbitSpacing.space12),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (_, value, __) {
              return TextField(
                controller: _controller,
                autofocus: true,
                maxLines: 3,
                minLines: 2,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style:
                    OrbitTypography.body.copyWith(color: palette.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Enter full shoot address',
                  hintStyle: OrbitTypography.bodySecondary
                      .copyWith(color: palette.textSecondary),
                  filled: true,
                  fillColor: palette.surfaceMuted,
                  suffixIcon: value.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear',
                          onPressed: _controller.clear,
                          icon: Icon(LucideIcons.x,
                              size: 16, color: palette.textSecondary),
                        )
                      : null,
                  border: const OutlineInputBorder(
                    borderRadius: OrbitRadius.input,
                    borderSide: BorderSide.none,
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: OrbitSpacing.space16),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _controller,
            builder: (_, value, __) {
              final canSave = value.text.trim().isNotEmpty;
              return Row(
                children: [
                  Expanded(
                    child: OrbitSecondaryButton(
                      label: 'Cancel',
                      height: OrbitSpacing.minTouchTarget,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: OrbitSpacing.space12),
                  Expanded(
                    child: OrbitPrimaryButton(
                      label: 'Save',
                      height: OrbitSpacing.minTouchTarget,
                      onPressed: canSave ? _submit : null,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

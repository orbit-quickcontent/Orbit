import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../analytics/analytics_service.dart';
import '../../../core/api_client.dart';
import '../../../services/media_upload_service.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../features/map/data/routing_service.dart';
import '../../../services/location_service.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_map_workspace.dart';
import '../../../shared/widgets/orbit_route_timeline.dart';

class ActiveJobScreen extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic>? initialBooking;

  const ActiveJobScreen({
    super.key,
    required this.bookingId,
    this.initialBooking,
  });

  @override
  State<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends State<ActiveJobScreen> {
  Map<String, dynamic>? _booking;
  bool _isLoading = true;
  bool _isActionRunning = false;
  RouteResult? _liveRoute;
  Timer? _shootTimer;
  int _shootSeconds = 0;

  // Checklist State for Content Creation
  bool _chkLocation = true;
  bool _chkFraming = true;
  bool _chkMainHook = false;
  bool _chkBroll = false;
  bool _chkFinalClip = false;

  // Upload progress state
  double _uploadProgress = 0.0;
  bool _isUploadingFiles = false;
  String _uploadStatusText = 'Select shoot video clips to upload';
  String? _uploadError;
  List<UploadedClipResult> _uploadedClips = [];

  // Peak-End Review state ("AWESOME!" sheet)
  int _clientRating = 5;
  final Set<String> _selectedTags = {'On-Time Client'};
  final TextEditingController _feedbackCtrl = TextEditingController();

  static const List<String> _reviewTags = [
    'On-Time Client',
    'Great Venue',
    'Clear Brief',
    'Smooth Pay',
  ];

  static const List<String> _stages = [
    'ACCEPTED',
    'EN_ROUTE',
    'ARRIVED',
    'SHOOTING',
    'UPLOADING',
    'COMPLETED',
  ];

  @override
  void initState() {
    super.initState();
    partnerAnalytics.trackScreenView('partner_active_job');
    if (widget.initialBooking != null) {
      _booking = widget.initialBooking;
      _isLoading = false;
      final currentStatus =
          (_booking?['status'] as String? ?? '').toUpperCase();
      if (currentStatus == 'SHOOTING') {
        _startShootTimer();
      }
    } else {
      partnerLocationService.startTracking(
        sendToBackend: true,
        bookingId: widget.bookingId,
      );
      _loadJob();
    }
  }

  @override
  void didUpdateWidget(covariant ActiveJobScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialBooking != oldWidget.initialBooking &&
        widget.initialBooking != null) {
      setState(() {
        _booking = widget.initialBooking;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    partnerLocationService.setActiveBookingId(null);
    _shootTimer?.cancel();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  void _startShootTimer() {
    _shootTimer?.cancel();
    _shootTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _shootSeconds++);
    });
  }

  Future<void> _loadJob() async {
    try {
      final res = await partnerApiClient.get('/bookings/${widget.bookingId}');
      if (mounted) {
        setState(() {
          _booking = res.data;
          _isLoading = false;
          final currentStatus =
              (_booking?['status'] as String? ?? '').toUpperCase();
          if (currentStatus == 'SHOOTING' && _shootTimer == null) {
            _startShootTimer();
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(
    String action, {
    Map<String, dynamic>? payload,
  }) async {
    setState(() => _isActionRunning = true);
    OrbitMotion.lightTap();

    try {
      if (action == 'en-route' || action == 'en_route') {
        partnerAnalytics.trackNavigationStarted(bookingId: widget.bookingId);
      } else if (action == 'arrived') {
        partnerAnalytics.trackArrival(bookingId: widget.bookingId);
      } else if (action == 'start-shoot') {
        partnerAnalytics.trackShootStarted(bookingId: widget.bookingId);
        _startShootTimer();
      } else if (action == 'complete-shoot') {
        _shootTimer?.cancel();
        partnerAnalytics.trackShootCompleted(
          bookingId: widget.bookingId,
          durationMinutes: (_shootSeconds / 60).ceil(),
        );
      }

      await partnerApiClient.post(
        '/bookings/${widget.bookingId}/$action',
        data: payload,
      );
      await _loadJob();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to update job status. Please retry.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isActionRunning = false);
    }
  }

  Future<void> _pickAndUploadVideos({required bool fromCamera}) async {
    if (_isUploadingFiles) return;
    setState(() => _uploadError = null);

    try {
      final List<XFile> clips;
      if (fromCamera) {
        final single = await partnerMediaUploadService.pickVideoClip(
          source: ImageSource.camera,
        );
        if (single == null) return;
        clips = [single];
      } else {
        final multi = await partnerMediaUploadService.pickMultipleVideos();
        if (multi.isNotEmpty) {
          clips = multi;
        } else {
          final single = await partnerMediaUploadService.pickVideoClip(
            source: ImageSource.gallery,
          );
          if (single == null) return;
          clips = [single];
        }
      }

      if (!mounted) return;
      setState(() {
        _isUploadingFiles = true;
        _uploadProgress = 0.02;
        _uploadStatusText = 'Starting upload of ${clips.length} clip(s)...';
      });

      final results = await partnerMediaUploadService.uploadClipsAndFinalize(
        bookingId: widget.bookingId,
        clips: clips,
        onProgress: (progress, statusText) {
          if (!mounted) return;
          setState(() {
            _uploadProgress = progress;
            _uploadStatusText = statusText;
          });
        },
      );

      if (!mounted) return;
      setState(() {
        _uploadedClips = results;
        _uploadProgress = 1.0;
        _isUploadingFiles = false;
        _uploadStatusText =
            'Uploaded ${results.length} clip(s) · Synced with Editor Studio';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploadingFiles = false;
        _uploadError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _formatTimer(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  int _getStageIndex(String status) {
    final s = status.toUpperCase();
    if (s == 'DISPATCHING' || s == 'PARTNER_ASSIGNED' || s == 'ACCEPTED') {
      return 0;
    }
    if (s == 'EN_ROUTE' || s == 'EN-ROUTE') return 1;
    if (s == 'ARRIVED') return 2;
    if (s == 'SHOOTING') return 3;
    if (s == 'UPLOADING' || s == 'DELIVERED') return 4;
    if (s == 'COMPLETED' || s == 'PAYOUT_COMPLETED') return 5;
    return _stages.indexOf(s).clamp(0, 5);
  }

  String _initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'CL';
    if (parts.length == 1) {
      return parts.first
          .substring(0, parts.first.length >= 2 ? 2 : 1)
          .toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);

    if (_isLoading) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: OrbitTheme.systemUiFor(context),
        child: Scaffold(
          backgroundColor: palette.background,
          body: Center(
            child: CircularProgressIndicator(color: palette.primary),
          ),
        ),
      );
    }

    final status = (_booking?['status'] as String? ?? 'ACCEPTED').toUpperCase();
    final stageIdx = _getStageIndex(status);
    final isShooting = status == 'SHOOTING';
    final isUploading = status == 'UPLOADING' || _uploadProgress > 0;
    final isCompleted = status == 'COMPLETED' || stageIdx >= 5;

    final clientName = _booking?['client']?['name'] ??
        _booking?['user']?['name'] ??
        'ORBIT Client';
    final locationName =
        _booking?['locationName'] ?? _booking?['address'] ?? 'Confirmed Venue';
    final pkgName = _booking?['package']?['name'] ?? 'Shoot Package';
    final earning = _booking?['partnerSalary'] ??
        _booking?['earning'] ??
        _booking?['package']?['partnerPayout'] ??
        0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: Stack(
          children: [
            // ── 1. Fullscreen MapLibre Navigation Workspace ──────────────────
            OrbitMapWorkspace(
              isOnline: true,
              isNavigating: stageIdx <= 1,
              showVenuePill: stageIdx >= 2,
              activeBookingId: widget.bookingId,
              controlsBottomOffset: (stageIdx == 2 || isCompleted) ? 392 : 256,
              destination: LatLng(
                (_booking?['latitude'] as num?)?.toDouble() ?? 20.5937,
                (_booking?['longitude'] as num?)?.toDouble() ?? 78.9629,
              ),
              destinationAddress: locationName,
              onRouteUpdated: (route) {
                if (mounted) setState(() => _liveRoute = route);
              },
            ),

            // ── 2. Top Header (Navigation Banner OR Map Action Row) ──────────
            if (stageIdx <= 1)
              SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: palette.borderSubtle),
                      boxShadow: palette.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: palette.primaryTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.navigation_rounded,
                            color: palette.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _liveRoute != null
                                    ? (_liveRoute!.nextStepDistance.isNotEmpty
                                        ? '${_liveRoute!.nextStepDistance} · ${_liveRoute!.nextInstruction}'
                                        : _liveRoute!.nextInstruction)
                                    : 'Calculating live MapLibre route...',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: OrbitTypography.titleMedium.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _liveRoute != null
                                    ? '${_liveRoute!.formattedDistance} · ${_liveRoute!.formattedDuration} (ETA ${_liveRoute!.formattedArrivalTime}) · $locationName'
                                    : 'Toward $locationName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: OrbitTypography.caption.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SafeArea(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Material(
                        color: palette.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => context.go('/work'),
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: palette.borderSubtle),
                              boxShadow: palette.cardShadow,
                            ),
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: palette.textPrimary,
                              size: 21,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: palette.primaryTint,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.surface, width: 2),
                          boxShadow: palette.cardShadow,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _initialsFor(clientName),
                          style: OrbitTypography.caption.copyWith(
                            color: palette.accentText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // ── 3. Bottom Progressive Stage Sheet ──────────────────────────
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.of(context).padding.bottom > 0
                      ? MediaQuery.of(context).padding.bottom + 12
                      : 22,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(28),
                  ),
                  border: Border(
                    top: BorderSide(color: palette.borderSubtle),
                  ),
                  boxShadow: palette.sheetShadow,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: palette.borderStrong,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Stage 0 & 1: ACCEPTED / EN ROUTE
                      if (stageIdx <= 1) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Client notified',
                                    style: OrbitTypography.caption.copyWith(
                                      color: palette.accentText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    clientName,
                                    style: OrbitTypography.titleLarge.copyWith(
                                      color: palette.textPrimary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                _buildCircleContactBtn(
                                  icon: Icons.call_outlined,
                                  palette: palette,
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Connecting masked call to client...'),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                _buildCircleContactBtn(
                                  icon: Icons.chat_bubble_outline_rounded,
                                  palette: palette,
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Opening client quick-chat...'),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: palette.divider),
                        const SizedBox(height: 12),
                        OrbitRouteTimeline(
                          originLabel: 'Your Current Location',
                          destinationLabel: locationName,
                        ),
                        const SizedBox(height: 18),
                        OrbitPrimaryButton(
                          label: stageIdx == 0
                              ? 'Start Navigation'
                              : "I've Arrived",
                          icon: stageIdx == 0
                              ? Icons.navigation_rounded
                              : Icons.check_circle_rounded,
                          isLoading: _isActionRunning,
                          onPressed: () => _updateStatus(
                            stageIdx == 0 ? 'en-route' : 'arrived',
                          ),
                        ),
                      ]

                      // Stage 2: YOU ARRIVED (matches right reference screen)
                      else if (stageIdx == 2) ...[
                        Row(
                          children: [
                            const SizedBox(width: 36),
                            Expanded(
                              child: Center(
                                child: Text(
                                  'YOU ARRIVED',
                                  style: OrbitTypography.headlineSmall.copyWith(
                                    color: palette.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => context.go('/work'),
                              icon: Icon(
                                Icons.close_rounded,
                                color: palette.textSecondary,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Client & Payout Header
                        Row(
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
                                _initialsFor(clientName),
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
                                    clientName.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: OrbitTypography.titleMedium.copyWith(
                                      color: palette.textPrimary,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.star_rounded,
                                        color: palette.ratingGold,
                                        size: 15,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '4.9',
                                        style: OrbitTypography.caption.copyWith(
                                          color: palette.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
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
                                Text(
                                  '₹$earning',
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
                                Text(
                                  '30 min',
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
                        Divider(height: 1, color: palette.divider),
                        const SizedBox(height: 14),

                        Text(
                          'SHOOT ROUTE',
                          style: OrbitTypography.caption.copyWith(
                            color: palette.textSecondary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OrbitRouteTimeline(
                          originLabel: 'Arrival Checkpoint',
                          originTime: 'On Site',
                          destinationLabel: '$locationName ($pkgName)',
                          destinationTime: '30 min',
                        ),
                        const SizedBox(height: 18),

                        OrbitPrimaryButton(
                          label: 'Start Shoot',
                          icon: Icons.videocam_rounded,
                          isLoading: _isActionRunning,
                          onPressed: () => _updateStatus('start-shoot'),
                        ),
                      ]

                      // Stage 3: SHOOTING (Zeigarnik Shoot Checklist + Timer)
                      else if (isShooting) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.danger,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Shooting in Progress',
                                  style: OrbitTypography.labelLarge.copyWith(
                                    color: palette.danger,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              _formatTimer(_shootSeconds),
                              style: OrbitTypography.tabularFigures(
                                OrbitTypography.headlineSmall.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.surfaceElevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: palette.borderSubtle),
                          ),
                          child: Column(
                            children: [
                              _buildChecklistRow(
                                'Location confirmed',
                                _chkLocation,
                                () => setState(
                                    () => _chkLocation = !_chkLocation),
                                palette,
                              ),
                              _buildChecklistRow(
                                'Vertical framing & 4K 60fps set',
                                _chkFraming,
                                () =>
                                    setState(() => _chkFraming = !_chkFraming),
                                palette,
                              ),
                              _buildChecklistRow(
                                'Main subject & hook captured',
                                _chkMainHook,
                                () => setState(
                                    () => _chkMainHook = !_chkMainHook),
                                palette,
                              ),
                              _buildChecklistRow(
                                'Cinematic B-Roll captured',
                                _chkBroll,
                                () => setState(() => _chkBroll = !_chkBroll),
                                palette,
                              ),
                              _buildChecklistRow(
                                'Final clip & audio synced',
                                _chkFinalClip,
                                () => setState(
                                    () => _chkFinalClip = !_chkFinalClip),
                                palette,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        OrbitPrimaryButton(
                          label: 'Finish Shoot & Upload',
                          icon: Icons.arrow_forward_rounded,
                          isLoading: _isActionRunning,
                          onPressed: () => _updateStatus('complete-shoot'),
                        ),
                      ]

                      // Stage 4: UPLOADING FOOTAGE
                      else if (isUploading && !isCompleted) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _isUploadingFiles
                                  ? 'Uploading Footage'
                                  : (_uploadProgress >= 1.0
                                      ? 'Footage Uploaded'
                                      : 'Upload Raw Footage'),
                              style: OrbitTypography.titleLarge.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                            Text(
                              '${(_uploadProgress * 100).toInt()}%',
                              style: OrbitTypography.tabularFigures(
                                OrbitTypography.titleMedium.copyWith(
                                  color: palette.accentText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _uploadedClips.isNotEmpty
                              ? '${_uploadedClips.length} clip(s) synced · $_uploadStatusText'
                              : _uploadStatusText,
                          style: OrbitTypography.caption.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        if (_uploadError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _uploadError!,
                            style: OrbitTypography.caption.copyWith(
                              color: palette.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: _uploadProgress,
                            backgroundColor: palette.surfaceElevated,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              palette.primary,
                            ),
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_uploadProgress < 1.0)
                          Row(
                            children: [
                              Expanded(
                                child: OrbitSecondaryButton(
                                  label: 'Record Video',
                                  icon: Icons.videocam_outlined,
                                  onPressed: _isUploadingFiles
                                      ? null
                                      : () => _pickAndUploadVideos(
                                          fromCamera: true),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OrbitPrimaryButton(
                                  label: 'Select Clips',
                                  icon: Icons.video_library_outlined,
                                  isLoading: _isUploadingFiles,
                                  onPressed: _isUploadingFiles
                                      ? null
                                      : () => _pickAndUploadVideos(
                                          fromCamera: false),
                                ),
                              ),
                            ],
                          ),
                        if (_uploadProgress >= 1.0)
                          OrbitAcceptButton(
                            label: 'Complete & Claim Earnings',
                            isLoading: _isActionRunning,
                            onPressed: () => _updateStatus('complete'),
                          ),
                      ]

                      // Stage 5: COMPLETED -> "AWESOME!" (matches left screen)
                      else ...[
                        Row(
                          children: [
                            const SizedBox(width: 36),
                            Expanded(
                              child: Center(
                                child: Text(
                                  'AWESOME!',
                                  style: OrbitTypography.headlineSmall.copyWith(
                                    color: palette.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => context.go('/work'),
                              icon: Icon(
                                Icons.close_rounded,
                                color: palette.textSecondary,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        Center(
                          child: Text(
                            '₹$earning added to wallet · Rate $clientName',
                            style: OrbitTypography.bodyMedium.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Interactive 5 Gold Star Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(5, (idx) {
                            final starNum = idx + 1;
                            final active = starNum <= _clientRating;
                            return IconButton(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                setState(() => _clientRating = starNum);
                              },
                              icon: Icon(
                                Icons.star_rounded,
                                size: 36,
                                color: active
                                    ? palette.ratingGold
                                    : palette.borderStrong,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 10),

                        // Soft Feedback Text Field
                        TextField(
                          controller: _feedbackCtrl,
                          maxLines: 2,
                          style: OrbitTypography.bodyMedium.copyWith(
                            color: palette.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Say something about this shoot experience',
                            hintStyle: OrbitTypography.bodyMedium.copyWith(
                              color: palette.textMuted,
                            ),
                            filled: true,
                            fillColor: palette.surfaceElevated,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.all(14),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Highlight Chips Row (Cobalt Border + Tint when active)
                        Center(
                          child: Text(
                            'SHOOT HIGHLIGHTS',
                            style: OrbitTypography.caption.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: _reviewTags.map((tag) {
                            final selected = _selectedTags.contains(tag);
                            return GestureDetector(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (selected) {
                                    _selectedTags.remove(tag);
                                  } else {
                                    _selectedTags.add(tag);
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.primaryTint
                                      : palette.surface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: selected
                                        ? palette.primary
                                        : palette.borderSubtle,
                                    width: selected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Text(
                                  tag,
                                  style: OrbitTypography.caption.copyWith(
                                    color: selected
                                        ? palette.accentText
                                        : palette.textPrimary,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),

                        OrbitPrimaryButton(
                          label: 'Submit & Return to Map',
                          onPressed: () async {
                            try {
                              await partnerApiClient.post(
                                '/bookings/${widget.bookingId}/rating',
                                data: {
                                  'rating': _clientRating,
                                  'feedback': _feedbackCtrl.text.trim(),
                                  'tags': _selectedTags.toList(),
                                },
                              );
                            } catch (_) {}
                            if (!context.mounted) return;
                            partnerAnalytics.trackJobCompleted(
                              bookingId: widget.bookingId,
                              payout: (earning is num) ? earning.toInt() : 0,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Shoot completed and sent to Editor Studio.',
                                ),
                              ),
                            );
                            context.go('/work');
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCircleContactBtn({
    required IconData icon,
    required OrbitPartnerPalette palette,
    required VoidCallback onTap,
  }) {
    return Material(
      color: palette.surfaceElevated,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Icon(icon, color: palette.primary, size: 20),
        ),
      ),
    );
  }

  Widget _buildChecklistRow(
    String title,
    bool isChecked,
    VoidCallback onToggle,
    OrbitPartnerPalette palette,
  ) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(
              isChecked
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              color: isChecked ? palette.primary : palette.textMuted,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: OrbitTypography.bodyMedium.copyWith(
                  color:
                      isChecked ? palette.textPrimary : palette.textSecondary,
                  decoration: isChecked ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

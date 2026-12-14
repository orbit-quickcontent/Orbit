import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_bottom_sheet.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../providers/partner_auth_provider.dart';

class PartnerOnboardingScreen extends ConsumerStatefulWidget {
  const PartnerOnboardingScreen({super.key});

  @override
  ConsumerState<PartnerOnboardingScreen> createState() =>
      _PartnerOnboardingScreenState();
}

class _PartnerOnboardingScreenState
    extends ConsumerState<PartnerOnboardingScreen> {
  String _selectedCity = 'Nagpur';
  String _selectedState = 'All of MH';
  final String _selectedCategory = 'Video Shoots';

  bool _stepGearDone = false;
  bool _stepPortfolioDone = false;
  bool _stepAadhaarDone = false;
  String _aadhaarInput = '';
  bool _stepProfilePicDone = false;
  bool _stepBankDone = false;
  final bool _stepLanguageDone = true;
  String _gearText = '';
  String _portfolioUrl = '';
  String _upiId = '';

  int get _completedStepsCount {
    int count = 0;
    if (_stepLanguageDone) count++;
    if (_stepGearDone) count++;
    if (_stepPortfolioDone) count++;
    if (_stepAadhaarDone) count++;
    if (_stepProfilePicDone) count++;
    if (_stepBankDone) count++;
    return count;
  }

  int get _remainingStepsCount => 6 - _completedStepsCount;

  String _capitalizeName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Creator';
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? '' : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  void _showCityPicker() {
    final palette = OrbitPartnerPalette.of(context);
    OrbitBottomSheet.show(
      context: context,
      title: 'Select Primary Base City',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          {'city': 'Nagpur', 'state': 'All of MH'},
          {'city': 'Delhi NCR', 'state': 'All of North India'},
          {'city': 'Mumbai', 'state': 'All of MH & Goa'},
          {'city': 'Bengaluru', 'state': 'All of Karnataka'},
        ]
            .map(
              (loc) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.location_on_outlined,
                  color: palette.primary,
                ),
                title: Text(
                  loc['city']!,
                  style: OrbitTypography.titleMedium.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  loc['state']!,
                  style: OrbitTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                trailing: _selectedCity == loc['city']
                    ? Icon(Icons.check_circle_rounded, color: palette.success)
                    : null,
                onTap: () {
                  setState(() {
                    _selectedCity = loc['city']!;
                    _selectedState = loc['state']!;
                  });
                  Navigator.pop(context);
                },
              ),
            )
            .toList(),
      ),
    );
  }

  void _openStepModal({
    required String title,
    required String subtitle,
    required Widget content,
    required VoidCallback onSave,
  }) {
    OrbitBottomSheet.show(
      context: context,
      title: title,
      subtitle: subtitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          content,
          const SizedBox(height: 22),
          OrbitPrimaryButton(
            label: 'Save & Continue',
            onPressed: () {
              onSave();
              Navigator.pop(context);
            },
          ),
        ],
      ),
    );
  }

  void _showBottomReviewSheet(String userName) {
    final palette = OrbitPartnerPalette.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: palette.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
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
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    Icons.close_rounded,
                    color: palette.textPrimary,
                    size: 24,
                  ),
                  onPressed: () => Navigator.pop(ctx),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Help',
                    style: OrbitTypography.labelLarge.copyWith(
                      color: palette.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Welcome back, ${_capitalizeName(userName)}',
              style: OrbitTypography.headlineMedium.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'You completed $_completedStepsCount step${_completedStepsCount > 1 ? 's' : ''}. Complete $_remainingStepsCount remaining step${_remainingStepsCount == 1 ? '' : 's'} or jump straight into your workspace.',
              style: OrbitTypography.bodyMedium.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            _buildProgressBar(palette),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review signup choices',
                    style: OrbitTypography.caption.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.primaryTint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.videocam_outlined,
                                  size: 14,
                                  color: palette.accentText,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  _selectedCategory,
                                  style: OrbitTypography.caption.copyWith(
                                    color: palette.accentText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _selectedCity,
                            style: OrbitTypography.titleLarge.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            'Operating region: $_selectedState',
                            style: OrbitTypography.caption.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Material(
                        color: palette.surface,
                        shape: const CircleBorder(),
                        child: IconButton(
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: palette.primary,
                          ),
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showCityPicker();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Need help?',
                        style: OrbitTypography.titleMedium.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Contact partner support anytime to finish setup.',
                        style: OrbitTypography.caption.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.primaryTint,
                  ),
                  child: Icon(
                    Icons.headset_mic_outlined,
                    color: palette.primary,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            OrbitPrimaryButton(
              label: 'Continue to Workspace',
              onPressed: () async {
                final nav = Navigator.of(ctx);
                final router = GoRouter.of(context);
                try {
                  await partnerApiClient.put('/partner/profile', data: {
                    'city': _selectedCity,
                    'state': _selectedState,
                    if (_gearText.trim().isNotEmpty)
                      'equipment': [_gearText.trim()],
                    if (_portfolioUrl.trim().isNotEmpty)
                      'bio': _portfolioUrl.trim(),
                  });
                  if (_upiId.trim().contains('@')) {
                    await partnerApiClient.put('/partner/bank-account', data: {
                      'upiId': _upiId.trim(),
                    });
                  }
                } catch (_) {}
                await ref
                    .read(partnerAuthProvider.notifier)
                    .completedOnboarding();
                nav.pop();
                router.go('/work');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(OrbitPartnerPalette palette) {
    return Row(
      children: List.generate(6, (index) {
        final isFilled = index < _completedStepsCount;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: index < 5 ? 6 : 0),
            height: 6,
            decoration: BoxDecoration(
              color: isFilled ? palette.primary : palette.borderSubtle,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildStepTile({
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isRecommended,
    required OrbitPartnerPalette palette,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: OrbitTypography.titleMedium.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: OrbitTypography.caption.copyWith(
                      color: isCompleted
                          ? palette.success
                          : (isRecommended
                              ? palette.accentText
                              : palette.textSecondary),
                      fontWeight: isCompleted || isRecommended
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.chevron_right_rounded,
              color: isCompleted ? palette.success : palette.textMuted,
              size: isCompleted ? 21 : 22,
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _modalInputDecoration(
    String label,
    OrbitPartnerPalette palette,
  ) {
    return InputDecoration(
      labelText: label,
      labelStyle: OrbitTypography.bodyMedium.copyWith(
        color: palette.textSecondary,
      ),
      filled: true,
      fillColor: palette.surfaceElevated,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.primary, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(partnerAuthProvider);
    final userName = user.name?.isNotEmpty == true ? user.name! : 'Utkarsh';
    final palette = OrbitPartnerPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          title: Text(
            'Orbit',
            style: OrbitTypography.headlineSmall.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Partner onboarding desk available 24/7 at 1800-ORBIT',
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Text(
                    'Help',
                    style: OrbitTypography.labelMedium.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              // ── Region Picker ─────────────────────────────────────────────
              GestureDetector(
                onTap: _showCityPicker,
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Signing up for',
                      style: OrbitTypography.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.videocam_outlined,
                          color: palette.primary,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$_selectedCity · $_selectedCategory',
                          style: OrbitTypography.labelLarge.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: palette.primary,
                          size: 20,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Welcome Headline ──────────────────────────────────────────
              Text(
                'Welcome, ${_capitalizeName(userName)}',
                style: OrbitTypography.displayMedium.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Complete $_remainingStepsCount more step${_remainingStepsCount == 1 ? '' : 's'} to start receiving shoots.',
                style: OrbitTypography.bodyLarge.copyWith(
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 16),

              // ── 6-Step Progress Bar ───────────────────────────────────────
              _buildProgressBar(palette),
              const SizedBox(height: 20),

              // ── Checklist Steps Card ──────────────────────────────────────
              OrbitCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _buildStepTile(
                      title: 'Camera & Mobile Gimbal Gear',
                      subtitle: _stepGearDone
                          ? 'Verified (iPhone 15 Pro / DJI Gimbal)'
                          : 'Recommended next step',
                      isCompleted: _stepGearDone,
                      isRecommended: !_stepGearDone,
                      palette: palette,
                      onTap: () {
                        final gearCtrl = TextEditingController(text: _gearText);
                        _openStepModal(
                          title: 'Camera Gear Details',
                          subtitle:
                              'Specify the phone camera or cinema rig you will film with.',
                          content: TextField(
                            controller: gearCtrl,
                            style: OrbitTypography.bodyLarge.copyWith(
                              color: palette.textPrimary,
                            ),
                            decoration: _modalInputDecoration(
                              'Primary Camera & Gimbal Model',
                              palette,
                            ),
                          ),
                          onSave: () => setState(() {
                            _gearText = gearCtrl.text.trim();
                            _stepGearDone = _gearText.isNotEmpty;
                          }),
                        );
                      },
                    ),
                    Divider(color: palette.divider, height: 1),
                    _buildStepTile(
                      title: 'Creator Portfolio & Sample Reels',
                      subtitle: _stepPortfolioDone
                          ? 'Completed'
                          : 'Instagram or Drive link',
                      isCompleted: _stepPortfolioDone,
                      isRecommended: false,
                      palette: palette,
                      onTap: () {
                        final linkCtrl =
                            TextEditingController(text: _portfolioUrl);
                        _openStepModal(
                          title: 'Reels Portfolio Link',
                          subtitle:
                              'Add your portfolio or Instagram link showcasing your shoot quality.',
                          content: TextField(
                            controller: linkCtrl,
                            style: OrbitTypography.bodyLarge.copyWith(
                              color: palette.textPrimary,
                            ),
                            decoration: _modalInputDecoration(
                              'Portfolio / Instagram URL',
                              palette,
                            ),
                          ),
                          onSave: () => setState(() {
                            _portfolioUrl = linkCtrl.text.trim();
                            _stepPortfolioDone = _portfolioUrl.isNotEmpty;
                          }),
                        );
                      },
                    ),
                    Divider(color: palette.divider, height: 1),
                    _buildStepTile(
                      title: 'Aadhaar Card / Government ID',
                      subtitle: _stepAadhaarDone
                          ? 'Verified'
                          : 'Identity verification',
                      isCompleted: _stepAadhaarDone,
                      isRecommended: false,
                      palette: palette,
                      onTap: () {
                        final aadhaarCtrl =
                            TextEditingController(text: _aadhaarInput);
                        _openStepModal(
                          title: 'Aadhaar Verification',
                          subtitle:
                              'Enter your 12-digit Aadhaar number for creator verification.',
                          content: TextField(
                            controller: aadhaarCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 14,
                            style: OrbitTypography.bodyLarge.copyWith(
                              color: palette.textPrimary,
                            ),
                            decoration: _modalInputDecoration(
                              '12-digit Aadhaar Number',
                              palette,
                            ),
                          ),
                          onSave: () => setState(() {
                            _aadhaarInput = aadhaarCtrl.text.trim();
                            _stepAadhaarDone = _aadhaarInput
                                    .replaceAll(RegExp(r'\D'), '')
                                    .length ==
                                12;
                          }),
                        );
                      },
                    ),
                    Divider(color: palette.divider, height: 1),
                    _buildStepTile(
                      title: 'Profile Picture',
                      subtitle: _stepProfilePicDone
                          ? 'Uploaded'
                          : 'Headshot for clients',
                      isCompleted: _stepProfilePicDone,
                      isRecommended: false,
                      palette: palette,
                      onTap: () {
                        _openStepModal(
                          title: 'Creator Headshot',
                          subtitle:
                              'Upload a clear, friendly photo for clients to recognize you.',
                          content: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: palette.primaryTint,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.camera_alt_outlined,
                                  color: palette.primary,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  'Tap below to confirm creator profile photo',
                                  style: OrbitTypography.bodyMedium.copyWith(
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          onSave: () =>
                              setState(() => _stepProfilePicDone = true),
                        );
                      },
                    ),
                    Divider(color: palette.divider, height: 1),
                    _buildStepTile(
                      title: 'Bank Account / UPI Details',
                      subtitle: _stepBankDone
                          ? 'Active for direct payouts'
                          : 'For daily earnings transfer',
                      isCompleted: _stepBankDone,
                      isRecommended: false,
                      palette: palette,
                      onTap: () {
                        final upiCtrl = TextEditingController(text: _upiId);
                        _openStepModal(
                          title: 'Payout Details',
                          subtitle:
                              'Enter your UPI ID for instant same-day shoot payouts.',
                          content: TextField(
                            controller: upiCtrl,
                            style: OrbitTypography.bodyLarge.copyWith(
                              color: palette.textPrimary,
                            ),
                            decoration: _modalInputDecoration(
                              'UPI ID / VPA',
                              palette,
                            ),
                          ),
                          onSave: () => setState(() {
                            _upiId = upiCtrl.text.trim();
                            _stepBankDone = _upiId.contains('@');
                          }),
                        );
                      },
                    ),
                    Divider(color: palette.divider, height: 1),
                    _buildStepTile(
                      title: 'Preferred Language & Categories',
                      subtitle: 'Completed',
                      isCompleted: true,
                      isRecommended: false,
                      palette: palette,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              OrbitPrimaryButton(
                label: 'Review Application & Continue',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => _showBottomReviewSheet(userName),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

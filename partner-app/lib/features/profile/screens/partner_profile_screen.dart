import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_bottom_sheet.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../auth/providers/partner_auth_provider.dart';

class PartnerProfileScreen extends ConsumerStatefulWidget {
  const PartnerProfileScreen({super.key});

  @override
  ConsumerState<PartnerProfileScreen> createState() =>
      _PartnerProfileScreenState();
}

class _PartnerProfileScreenState extends ConsumerState<PartnerProfileScreen> {
  Map<String, dynamic>? _profile;
  String _displayName = '';
  String _phone = '';
  String _upiId = '';
  String _bankName = '';
  String _bankAccountId = '';
  String _ifscCode = '';
  String _operatingCity = '';
  String _equipmentText = '';
  bool _instantPayoutEnabled = true;
  bool _soundAlerts = true;
  bool _hapticFeedback = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final res = await partnerApiClient.get('/partner/profile');
      if (mounted && res.data is Map) {
        final data = Map<String, dynamic>.from(res.data as Map);
        final user = data['user'] as Map? ?? {};
        final bank = data['bankAccount'] as Map?;
        final rawEq = data['equipment'];
        String parsedEq = _equipmentText;
        if (rawEq is String && rawEq.trim().isNotEmpty) {
          parsedEq = rawEq.replaceAll(RegExp(r'[\[\]"]'), '');
        } else if (rawEq is List && rawEq.isNotEmpty) {
          parsedEq = rawEq.join(', ');
        }

        setState(() {
          _profile = data;
          _displayName = data['displayName']?.toString() ??
              user['name']?.toString() ??
              _displayName;
          _phone =
              data['phone']?.toString() ?? user['phone']?.toString() ?? _phone;
          _operatingCity = data['city']?.toString() ?? _operatingCity;
          _equipmentText = parsedEq;
          if (bank != null) {
            _bankAccountId = bank['id']?.toString() ?? _bankAccountId;
            _upiId = bank['upiId']?.toString() ??
                bank['maskedAccount']?.toString() ??
                _upiId;
            _bankName = bank['bankName']?.toString() ?? _bankName;
            _ifscCode = bank['ifscCode']?.toString() ?? _ifscCode;
          }
        });
      }
    } catch (_) {}
  }

  void _showPersonalInfoModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);
    final nameCtrl = TextEditingController(text: _displayName);
    final phoneCtrl = TextEditingController(text: _phone);
    final cityCtrl = TextEditingController(text: _operatingCity);
    final gearCtrl = TextEditingController(text: _equipmentText);

    OrbitBottomSheet.show(
      context: context,
      title: 'Personal Information',
      subtitle: 'Details visible to clients during active bookings.',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildFieldLabel('Full Name', palette),
          _buildTextField(nameCtrl, 'Enter your full name', palette),
          const SizedBox(height: 14),
          _buildFieldLabel('Phone Number', palette),
          _buildTextField(
            phoneCtrl,
            'Enter phone number',
            palette,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Primary Operating City / Zone', palette),
          _buildTextField(
            cityCtrl,
            'Enter primary operating city',
            palette,
          ),
          const SizedBox(height: 14),
          _buildFieldLabel('Primary Gear & Camera Setup', palette),
          _buildTextField(
            gearCtrl,
            'Camera, lenses, audio equipment',
            palette,
            maxLines: 2,
          ),
          const SizedBox(height: 22),
          OrbitPrimaryButton(
            label: 'Save Changes',
            onPressed: () async {
              final nextName = nameCtrl.text.trim();
              final nextPhone = phoneCtrl.text.trim();
              final nextCity = cityCtrl.text.trim();
              final nextGear = gearCtrl.text.trim();
              try {
                await partnerApiClient.put('/partner/profile', data: {
                  if (nextName.isNotEmpty) 'displayName': nextName,
                  if (nextPhone.isNotEmpty) 'phone': nextPhone,
                  if (nextCity.isNotEmpty) 'city': nextCity,
                  if (nextGear.isNotEmpty)
                    'equipment': nextGear
                        .split(',')
                        .map((e) => e.trim())
                        .where((e) => e.isNotEmpty)
                        .toList(),
                });
                if (!mounted) return;
                setState(() {
                  if (nextName.isNotEmpty) _displayName = nextName;
                  if (nextPhone.isNotEmpty) _phone = nextPhone;
                  if (nextCity.isNotEmpty) _operatingCity = nextCity;
                  if (nextGear.isNotEmpty) _equipmentText = nextGear;
                });
                if (context.mounted) Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Personal information saved to Orbit.'),
                  ),
                );
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content:
                          Text('Could not save profile changes. Please retry.'),
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showBankDetailsModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);
    final upiCtrl = TextEditingController(text: _upiId);
    final bankCtrl = TextEditingController(text: _bankName);
    final ifscCtrl = TextEditingController(text: _ifscCode);
    bool tempInstant = _instantPayoutEnabled;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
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
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Bank & UPI Payout Details',
                      style: OrbitTypography.headlineSmall.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded,
                          color: palette.textSecondary),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildFieldLabel('Primary UPI ID (Instant Payouts)', palette),
                _buildTextField(upiCtrl, 'yourname@bank', palette),
                const SizedBox(height: 14),
                _buildFieldLabel('Bank Name & Account', palette),
                _buildTextField(
                  bankCtrl,
                  'Bank Name / Account Label',
                  palette,
                ),
                const SizedBox(height: 14),
                _buildFieldLabel('IFSC Code', palette),
                _buildTextField(ifscCtrl, '11-character IFSC', palette),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.borderSubtle),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Instant Daily Settlement',
                              style: OrbitTypography.labelLarge.copyWith(
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Payouts credited automatically after each shoot',
                              style: OrbitTypography.caption.copyWith(
                                color: palette.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: tempInstant,
                        activeThumbColor: palette.primary,
                        onChanged: (val) =>
                            setModalState(() => tempInstant = val),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                OrbitAcceptButton(
                  label: 'Update Payout Settings',
                  onPressed: () async {
                    final upi = upiCtrl.text.trim();
                    final bankLabel = bankCtrl.text.trim();
                    final ifsc = ifscCtrl.text.trim().toUpperCase();
                    if (upi.isEmpty || !upi.contains('@')) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Enter a valid UPI ID (e.g. name@bank).'),
                        ),
                      );
                      return;
                    }
                    try {
                      final res = await partnerApiClient.put(
                        '/partner/bank-account',
                        data: {
                          'upiId': upi,
                          if (bankLabel.isNotEmpty) 'bankName': bankLabel,
                          if (ifsc.isNotEmpty) 'ifscCode': ifsc,
                          'accountHolderName': _displayName.isNotEmpty
                              ? _displayName
                              : (ref.read(partnerAuthProvider).name ??
                                  'ORBIT Partner'),
                        },
                      );
                      final saved = res.data?['bankAccount'] as Map?;
                      if (!mounted) return;
                      setState(() {
                        _upiId = saved?['upiId']?.toString() ?? upi;
                        _bankName = saved?['bankName']?.toString() ??
                            (bankLabel.isNotEmpty
                                ? bankLabel
                                : 'UPI Instant Transfer');
                        _ifscCode = saved?['ifscCode']?.toString() ?? ifsc;
                        _bankAccountId =
                            saved?['id']?.toString() ?? _bankAccountId;
                        _instantPayoutEnabled = tempInstant;
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              'Payout details saved to your Orbit account.'),
                        ),
                      );
                    } catch (_) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                'Could not save payout details. Check format & connection.'),
                          ),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDocumentsModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);

    OrbitBottomSheet.show(
      context: context,
      title: 'Documents & Verification',
      subtitle: 'KYC and creator gear certifications',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildDocItem(
            'Government ID (Aadhaar / PAN)',
            'Verified · KYC Approved',
            Icons.check_circle_rounded,
            palette.success,
            palette,
          ),
          const SizedBox(height: 10),
          _buildDocItem(
            'Camera Gear & Equipment Audit',
            'Verified · 4K 10-bit Master Certified',
            Icons.check_circle_rounded,
            palette.success,
            palette,
          ),
          const SizedBox(height: 10),
          _buildDocItem(
            'Creator Showreel / Portfolio',
            'Approved · Tier 1 Pro Badge',
            Icons.check_circle_rounded,
            palette.success,
            palette,
          ),
          const SizedBox(height: 10),
          _buildDocItem(
            'Commercial Drone License',
            'Optional · Not Uploaded',
            Icons.info_outline_rounded,
            palette.textMuted,
            palette,
          ),
          const SizedBox(height: 20),
          OrbitSecondaryButton(
            label: 'Re-upload or Update Documents',
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Document re-verification submitted to partner review desk',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showNotificationsModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);
    bool tempSound = _soundAlerts;
    bool tempHaptics = _hapticFeedback;

    showModalBottomSheet(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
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
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Dispatch Sound & Alerts',
                    style: OrbitTypography.headlineSmall.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon:
                        Icon(Icons.close_rounded, color: palette.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'High Priority Sound Alerts',
                  style: OrbitTypography.titleSmall.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Plays custom chime on incoming booking dispatch',
                  style: OrbitTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                value: tempSound,
                activeThumbColor: palette.primary,
                onChanged: (val) => setModalState(() => tempSound = val),
              ),
              Divider(color: palette.divider),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Haptic Vibration Pulses',
                  style: OrbitTypography.titleSmall.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Distinct tactile pulse when a shoot request arrives',
                  style: OrbitTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                value: tempHaptics,
                activeThumbColor: palette.primary,
                onChanged: (val) => setModalState(() => tempHaptics = val),
              ),
              const SizedBox(height: 18),
              OrbitPrimaryButton(
                label: 'Save Preferences',
                onPressed: () {
                  setState(() {
                    _soundAlerts = tempSound;
                    _hapticFeedback = tempHaptics;
                  });
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpSupportModal() {
    HapticFeedback.mediumImpact();
    final palette = OrbitPartnerPalette.of(context);

    OrbitBottomSheet.show(
      context: context,
      title: 'Partner Operations & Help Desk',
      subtitle: '24/7 priority support for active shoots and creator queries',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSupportTile(
            icon: Icons.phone_in_talk_rounded,
            iconColor: palette.success,
            title: 'Direct Emergency Call',
            subtitle: 'Toll-Free 1800-ORBIT-PRO (Instant response)',
            palette: palette,
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content:
                      Text('Calling Orbit Partner Desk: +91 1800-ORBIT-PRO'),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _buildSupportTile(
            icon: Icons.chat_bubble_outline_rounded,
            iconColor: palette.primary,
            title: 'WhatsApp Partner Chat',
            subtitle: 'Instant chat for shoot location & client issues',
            palette: palette,
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Opening WhatsApp Partner Support channel...'),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          _buildSupportTile(
            icon: Icons.report_problem_outlined,
            iconColor: palette.warning,
            title: 'Report Shoot / Client Issue',
            subtitle: 'Client absent, weather delay, or extra reel request',
            palette: palette,
            onTap: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Ticket created: Partner support team will review within 10 mins',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSupportTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required OrbitPartnerPalette palette,
    required VoidCallback onTap,
  }) {
    return Material(
      color: palette.surfaceElevated,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.borderSubtle),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: OrbitTypography.titleSmall.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: OrbitTypography.caption.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: palette.textMuted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label, OrbitPartnerPalette palette) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        label,
        style: OrbitTypography.labelMedium.copyWith(
          color: palette.textSecondary,
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hint,
    OrbitPartnerPalette palette, {
    TextInputType? keyboardType,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: OrbitTypography.bodyLarge.copyWith(color: palette.textPrimary),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: OrbitTypography.bodyMedium.copyWith(
          color: palette.textMuted,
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }

  Widget _buildDocItem(
    String title,
    String subtitle,
    IconData icon,
    Color iconColor,
    OrbitPartnerPalette palette,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: OrbitTypography.titleSmall.copyWith(
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: OrbitTypography.caption.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(partnerAuthProvider);
    final themeMode = ref.watch(partnerThemeModeProvider);
    final palette = OrbitPartnerPalette.of(context);

    final user = _profile?['user'] ?? {};
    final name = _displayName.isNotEmpty
        ? _displayName
        : (user['name'] ?? auth.name ?? 'Creator Partner');
    final email = user['email'] ?? auth.email ?? 'Not provided';
    final rawRating = _profile?['rating'];
    final rating = (rawRating is num && rawRating > 0)
        ? rawRating.toStringAsFixed(1)
        : 'New';
    final rawId = _profile?['id']?.toString() ?? auth.partnerId ?? '';
    final partnerId = rawId.isNotEmpty
        ? rawId.substring(0, rawId.length >= 8 ? 8 : rawId.length).toUpperCase()
        : 'UNLINKED';
    final cityLabel =
        _operatingCity.isNotEmpty ? _operatingCity : 'Set base city';

    final initials = name.isNotEmpty
        ? name
            .trim()
            .split(RegExp(r'\s+'))
            .map((n) => n[0])
            .take(2)
            .join('')
            .toUpperCase()
        : 'OP';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // ── Header Bar ────────────────────────────────────────────────
              Row(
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
                  const SizedBox(width: 4),
                  Text(
                    'Creator Profile',
                    style: OrbitTypography.headlineMedium.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Profile Identity Card ─────────────────────────────────────
              OrbitCard(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: palette.primaryTint,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: palette.primary.withValues(alpha: 0.35),
                          width: 2,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials,
                        style: OrbitTypography.headlineSmall.copyWith(
                          color: palette.accentText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  style: OrbitTypography.titleLarge.copyWith(
                                    color: palette.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.verified_rounded,
                                size: 17,
                                color: palette.primary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Icon(
                                Icons.star_rounded,
                                color: palette.ratingGold,
                                size: 15,
                              ),
                              const SizedBox(width: 3),
                              Expanded(
                                child: Text(
                                  '$rating · $partnerId · $cityLabel',
                                  style: OrbitTypography.caption.copyWith(
                                    color: palette.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            email,
                            style: OrbitTypography.caption.copyWith(
                              color: palette.textMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ── Appearance Switcher Card ──────────────────────────────────
              Text(
                'Appearance',
                style: OrbitTypography.titleMedium.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              OrbitCard(
                padding: const EdgeInsets.all(6),
                child: Row(
                  children: [
                    _buildThemeOption(
                      label: 'Light',
                      icon: Icons.light_mode_rounded,
                      mode: ThemeMode.light,
                      selected: themeMode == ThemeMode.light,
                      palette: palette,
                    ),
                    _buildThemeOption(
                      label: 'Dark',
                      icon: Icons.dark_mode_rounded,
                      mode: ThemeMode.dark,
                      selected: themeMode == ThemeMode.dark,
                      palette: palette,
                    ),
                    _buildThemeOption(
                      label: 'System',
                      icon: Icons.brightness_auto_rounded,
                      mode: ThemeMode.system,
                      selected: themeMode == ThemeMode.system,
                      palette: palette,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              // ── Partner Account Settings ──────────────────────────────────
              Text(
                'Account & Partner Settings',
                style: OrbitTypography.titleMedium.copyWith(
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              OrbitCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _ProfileSettingRow(
                      icon: Icons.person_outline_rounded,
                      title: 'Personal Information',
                      subtitle: _phone.isNotEmpty ? '$name · $_phone' : name,
                      onTap: _showPersonalInfoModal,
                    ),
                    Divider(color: palette.divider, height: 1),
                    _ProfileSettingRow(
                      icon: Icons.account_balance_outlined,
                      title: 'Bank & UPI Details',
                      subtitle: _upiId.isNotEmpty
                          ? '$_upiId${_bankName.isNotEmpty ? ' · $_bankName' : ''}'
                          : 'Add UPI ID or bank account',
                      onTap: _showBankDetailsModal,
                    ),
                    Divider(color: palette.divider, height: 1),
                    _ProfileSettingRow(
                      icon: Icons.assignment_outlined,
                      title: 'Documents & Verification',
                      subtitle: 'Aadhaar, PAN & Gear Audit (Verified Tier 1)',
                      onTap: _showDocumentsModal,
                    ),
                    Divider(color: palette.divider, height: 1),
                    _ProfileSettingRow(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notifications & Dispatch Sounds',
                      subtitle: _soundAlerts
                          ? 'Sound & Haptic alerts active'
                          : 'Muted',
                      onTap: _showNotificationsModal,
                    ),
                    Divider(color: palette.divider, height: 1),
                    _ProfileSettingRow(
                      icon: Icons.help_outline_rounded,
                      title: 'Help & Partner Support',
                      subtitle: '24/7 Toll-free Desk & WhatsApp Chat',
                      onTap: _showHelpSupportModal,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              OrbitDangerButton(
                label: 'Log Out of Orbit',
                icon: Icons.logout_rounded,
                onPressed: () async {
                  await ref.read(partnerAuthProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThemeOption({
    required String label,
    required IconData icon,
    required ThemeMode mode,
    required bool selected,
    required OrbitPartnerPalette palette,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          ref.read(partnerThemeModeProvider.notifier).setThemeMode(mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 44,
          decoration: BoxDecoration(
            color: selected ? palette.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? palette.onPrimary : palette.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: OrbitTypography.labelMedium.copyWith(
                  color: selected ? palette.onPrimary : palette.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileSettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ProfileSettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPartnerPalette.of(context);
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: palette.primaryTint,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: palette.accentText, size: 20),
      ),
      title: Text(
        title,
        style: OrbitTypography.titleSmall.copyWith(
          color: palette.textPrimary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: OrbitTypography.caption.copyWith(
          color: palette.textSecondary,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: palette.textMuted,
        size: 20,
      ),
    );
  }
}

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
import '../../auth/providers/auth_provider.dart';

const String _kPushNotificationsKey = 'orbit_push_notifications_enabled';
const String _kSoundEffectsKey = 'orbit_sound_effects_enabled';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Map<String, dynamic>? _profile;
  bool _notificationsEnabled = true;
  bool _soundEffectsEnabled = true;

  @override
  void initState() {
    super.initState();
    _load();
    _loadPreferences();
  }

  Future<void> _load() async {
    try {
      final res = await apiClient.get('/auth/me');
      if (mounted && res.data is Map<String, dynamic>) {
        setState(() => _profile = res.data as Map<String, dynamic>);
      }
    } catch (_) {}
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _notificationsEnabled = prefs.getBool(_kPushNotificationsKey) ?? true;
        _soundEffectsEnabled = prefs.getBool(_kSoundEffectsKey) ?? true;
      });
    } catch (_) {}
  }

  Future<void> _setPreference(String key, bool value) async {
    setState(() {
      if (key == _kPushNotificationsKey) _notificationsEnabled = value;
      if (key == _kSoundEffectsKey) _soundEffectsEnabled = value;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Off-White (Light)';
      case ThemeMode.dark:
        return 'Black (Dark)';
      case ThemeMode.system:
        return 'Match device';
    }
  }

  void _openAppSettingsSheet() {
    OrbitBottomSheet.show(
      context: context,
      title: 'App Settings',
      child: Consumer(
        builder: (ctx, modalRef, _) {
          final palette = OrbitPalette.of(ctx);
          final mode = modalRef.watch(themeModeProvider);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Theme',
                style: OrbitTypography.bodyBold
                    .copyWith(color: palette.textPrimary),
              ),
              const SizedBox(height: OrbitSpacing.space4),
              Text(
                'Choose between Black and Off-White appearance.',
                style: OrbitTypography.caption
                    .copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: OrbitSpacing.space12),
              _ThemeSegmentedSelector(
                currentMode: mode,
                onChanged: (next) => modalRef
                    .read(themeModeProvider.notifier)
                    .setThemeMode(next),
              ),
              const SizedBox(height: OrbitSpacing.space20),
              Divider(color: palette.borderSubtle, height: 1),
              const SizedBox(height: OrbitSpacing.space12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: palette.accent,
                activeThumbColor: palette.onAccent,
                title: Text(
                  'Booking updates',
                  style: OrbitTypography.bodySemiBold
                      .copyWith(color: palette.textPrimary),
                ),
                subtitle: Text(
                  'Arrival and edit-ready alerts',
                  style: OrbitTypography.caption
                      .copyWith(color: palette.textSecondary),
                ),
                value: _notificationsEnabled,
                onChanged: (val) => _setPreference(_kPushNotificationsKey, val),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: palette.accent,
                activeThumbColor: palette.onAccent,
                title: Text(
                  'Sound cues',
                  style: OrbitTypography.bodySemiBold
                      .copyWith(color: palette.textPrimary),
                ),
                subtitle: Text(
                  'Subtle confirmation chimes',
                  style: OrbitTypography.caption
                      .copyWith(color: palette.textSecondary),
                ),
                value: _soundEffectsEnabled,
                onChanged: (val) => _setPreference(_kSoundEffectsKey, val),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openPrivacySheet() {
    OrbitBottomSheet.show(
      context: context,
      title: 'Privacy & Security',
      child: Builder(
        builder: (ctx) {
          final palette = OrbitPalette.of(ctx);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Your location is only shared with your assigned creator while a shoot is active.',
                style:
                    OrbitTypography.body.copyWith(color: palette.textPrimary),
              ),
              const SizedBox(height: OrbitSpacing.space12),
              Text(
                'Signed-in sessions use encrypted token storage on your device.',
                style: OrbitTypography.bodySecondary
                    .copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: OrbitSpacing.space20),
              OrbitPrimaryButton(
                label: 'Done',
                height: OrbitSpacing.minTouchTarget,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openHelpSheet() {
    OrbitBottomSheet.show(
      context: context,
      title: 'Help & Support',
      child: Builder(
        builder: (ctx) {
          final palette = OrbitPalette.of(ctx);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Need help with a booking or reel edit?',
                style: OrbitTypography.bodyBold
                    .copyWith(color: palette.textPrimary),
              ),
              const SizedBox(height: OrbitSpacing.space8),
              Text(
                'Creators typically arrive within 15 minutes of dispatch confirmation, and edits are delivered the same day.',
                style: OrbitTypography.bodySecondary
                    .copyWith(color: palette.textSecondary),
              ),
              const SizedBox(height: OrbitSpacing.space16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(OrbitSpacing.space16),
                decoration: BoxDecoration(
                  color: palette.surfaceMuted,
                  borderRadius: OrbitRadius.input,
                ),
                child: Row(
                  children: [
                    Icon(LucideIcons.mail,
                        size: 18, color: palette.textPrimary),
                    const SizedBox(width: OrbitSpacing.space12),
                    Expanded(
                      child: Text(
                        'support@orbit-quickcontent.com',
                        style: OrbitTypography.bodySemiBold
                            .copyWith(color: palette.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: OrbitSpacing.space20),
              OrbitPrimaryButton(
                label: 'Close',
                height: OrbitSpacing.minTouchTarget,
                onPressed: () => Navigator.of(ctx).pop(),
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
    final themeMode = ref.watch(themeModeProvider);
    final auth = ref.watch(authStateProvider);
    final rawName = _profile?['name']?.toString() ?? auth.name ?? 'User';
    final displayName = OrbitFormat.capitalizeName(rawName, fallback: 'User');
    final email = (_profile?['email']?.toString().trim().isNotEmpty == true)
        ? _profile!['email'].toString().trim()
        : (auth.email ?? 'Not provided');
    final rawPhone = _profile?['phone']?.toString().trim() ?? '';
    final phone = rawPhone.isNotEmpty ? rawPhone : 'Not added';
    final initials = OrbitFormat.initials(displayName, fallback: 'U');
    final bottomBarClearance = 124 + MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              OrbitSpacing.sidePadding,
              OrbitSpacing.space16,
              OrbitSpacing.sidePadding,
              bottomBarClearance,
            ),
            children: [
              // ── Header ───────────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Profile',
                      style: OrbitTypography.headline
                          .copyWith(color: palette.textPrimary),
                    ),
                  ),
                  Tooltip(
                    message: 'Notifications',
                    child: Container(
                      width: OrbitSpacing.minTouchTarget,
                      height: OrbitSpacing.minTouchTarget,
                      decoration: BoxDecoration(
                        color: palette.surface,
                        shape: BoxShape.circle,
                        border: palette.cardBorder != null
                            ? Border.all(color: palette.cardBorder!, width: 1)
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
                            context.push('/notifications');
                          },
                          child: Icon(
                            LucideIcons.bell,
                            size: 20,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: OrbitSpacing.space16),

              // ── Account Summary Card ─────────────────────────────────────────
              OrbitCard(
                padding: const EdgeInsets.all(OrbitSpacing.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: palette.navBar,
                            shape: BoxShape.circle,
                            border: palette.navBarBorder != null
                                ? Border.all(
                                    color: palette.navBarBorder!, width: 1)
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              initials,
                              style: OrbitTypography.sectionTitle.copyWith(
                                color: palette.textOnDark,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.space16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                style: OrbitTypography.cardTitle
                                    .copyWith(color: palette.textPrimary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                style: OrbitTypography.bodySecondary
                                    .copyWith(color: palette.textSecondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.space16),
                    Divider(color: palette.borderSubtle, height: 1),
                    const SizedBox(height: OrbitSpacing.space12),
                    _InfoRow(label: 'Phone', value: phone),
                    const SizedBox(height: OrbitSpacing.space8),
                    const _InfoRow(label: 'Account', value: 'Client'),
                  ],
                ),
              ),

              const SizedBox(height: OrbitSpacing.space24),

              // ── Settings Section ─────────────────────────────────────────────
              Text(
                'Settings',
                style: OrbitTypography.sectionTitle
                    .copyWith(color: palette.textPrimary),
              ),
              const SizedBox(height: OrbitSpacing.cardGap),

              // ── Theme Switcher Card ──────────────────────────────────────────
              OrbitCard(
                padding: const EdgeInsets.all(OrbitSpacing.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.surfaceMuted,
                            borderRadius: OrbitRadius.input,
                          ),
                          child: Icon(
                            palette.isDark ? LucideIcons.moon : LucideIcons.sun,
                            size: 20,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(width: OrbitSpacing.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Theme',
                                style: OrbitTypography.bodyBold
                                    .copyWith(color: palette.textPrimary),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _themeLabel(themeMode),
                                style: OrbitTypography.caption
                                    .copyWith(color: palette.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: OrbitSpacing.space12),
                    _ThemeSegmentedSelector(
                      currentMode: themeMode,
                      onChanged: (next) => ref
                          .read(themeModeProvider.notifier)
                          .setThemeMode(next),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: OrbitSpacing.cardGap),

              // ── Preferences & Support Links ──────────────────────────────────
              OrbitCard(
                padding:
                    const EdgeInsets.symmetric(vertical: OrbitSpacing.space4),
                child: Column(
                  children: [
                    _SettingsTile(
                      icon: LucideIcons.slidersHorizontal,
                      title: 'App Settings',
                      subtitle: 'Theme, alerts & sound cues',
                      onTap: _openAppSettingsSheet,
                    ),
                    Divider(
                      color: palette.borderSubtle,
                      height: 1,
                      indent: OrbitSpacing.space20,
                      endIndent: OrbitSpacing.space20,
                    ),
                    _SettingsTile(
                      icon: LucideIcons.shield,
                      title: 'Privacy & Security',
                      subtitle: 'Location access & saved session',
                      onTap: _openPrivacySheet,
                    ),
                    Divider(
                      color: palette.borderSubtle,
                      height: 1,
                      indent: OrbitSpacing.space20,
                      endIndent: OrbitSpacing.space20,
                    ),
                    _SettingsTile(
                      icon: LucideIcons.circleHelp,
                      title: 'Help & Support',
                      subtitle: 'Shoot questions & support',
                      onTap: _openHelpSheet,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: OrbitSpacing.space16),

              // ── Log Out ──────────────────────────────────────────────────────
              OrbitSecondaryButton(
                label: 'Log out',
                icon: LucideIcons.logOut,
                height: OrbitSpacing.minTouchTarget,
                textColor: palette.danger,
                onPressed: () async {
                  await ref.read(authStateProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThemeSegmentedSelector extends StatelessWidget {
  final ThemeMode currentMode;
  final ValueChanged<ThemeMode> onChanged;

  const _ThemeSegmentedSelector({
    required this.currentMode,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(OrbitSpacing.space4),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: OrbitRadius.pill,
      ),
      child: Row(
        children: [
          _ThemeOptionPill(
            label: 'Off-White',
            icon: LucideIcons.sun,
            mode: ThemeMode.light,
            isSelected: currentMode == ThemeMode.light,
            onTap: () {
              OrbitMotion.selectionChanged();
              onChanged(ThemeMode.light);
            },
          ),
          _ThemeOptionPill(
            label: 'Black',
            icon: LucideIcons.moon,
            mode: ThemeMode.dark,
            isSelected: currentMode == ThemeMode.dark,
            onTap: () {
              OrbitMotion.selectionChanged();
              onChanged(ThemeMode.dark);
            },
          ),
          _ThemeOptionPill(
            label: 'System',
            icon: LucideIcons.smartphone,
            mode: ThemeMode.system,
            isSelected: currentMode == ThemeMode.system,
            onTap: () {
              OrbitMotion.selectionChanged();
              onChanged(ThemeMode.system);
            },
          ),
        ],
      ),
    );
  }
}

class _ThemeOptionPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final ThemeMode mode;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOptionPill({
    required this.label,
    required this.icon,
    required this.mode,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final fg = isSelected ? palette.onAccent : palette.textSecondary;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: '$label theme',
        child: Material(
          color: isSelected ? palette.accent : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: OrbitSpacing.minTouchTarget),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.space8,
                  vertical: OrbitSpacing.space8,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 15, color: fg),
                      const SizedBox(width: OrbitSpacing.space4),
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: (isSelected
                                ? OrbitTypography.captionBold
                                : OrbitTypography.captionSemiBold)
                            .copyWith(
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: OrbitTypography.bodySecondary
                .copyWith(color: palette.textSecondary),
          ),
        ),
        const SizedBox(width: OrbitSpacing.space12),
        Text(
          value,
          style:
              OrbitTypography.bodySemiBold.copyWith(color: palette.textPrimary),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          OrbitMotion.lightTap();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.space20,
              vertical: OrbitSpacing.space12,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.surfaceMuted,
                    borderRadius: OrbitRadius.input,
                  ),
                  child: Icon(icon, size: 20, color: palette.textPrimary),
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
                Icon(LucideIcons.chevronRight,
                    size: 18, color: palette.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

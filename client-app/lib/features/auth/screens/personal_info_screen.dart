import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../providers/auth_provider.dart';

class PersonalInfoScreen extends ConsumerStatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  ConsumerState<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends ConsumerState<PersonalInfoScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  bool _isLoading = false;
  String? _error;
  int _selectedPersonaIndex = 0;

  final List<Map<String, dynamic>> _personas = const [
    {'name': 'Creator', 'icon': LucideIcons.clapperboard},
    {'name': 'Business', 'icon': LucideIcons.briefcase},
    {'name': 'Artist', 'icon': LucideIcons.sparkles},
    {'name': 'Personal', 'icon': LucideIcons.user},
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submitInfo() async {
    final rawName = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    if (rawName.isEmpty) {
      setState(() => _error = 'Please enter your full name');
      return;
    }

    final formattedName = OrbitFormat.capitalizeName(rawName, fallback: 'Guest');

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await apiClient.put('/users/me', data: {
        'name': formattedName,
        'phone': phone,
        'address': address,
        'persona': _personas[_selectedPersonaIndex]['name'],
      });
      await ref.read(authStateProvider.notifier).updateDisplayName(formattedName);
      if (mounted) context.go('/home');
    } catch (_) {
      await ref.read(authStateProvider.notifier).updateDisplayName(formattedName);
      if (mounted) context.go('/home');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            'Complete profile',
            style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: OrbitSpacing.sidePadding,
              vertical: OrbitSpacing.space12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tell us about you',
                  style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space8),
                Text(
                  'Helps us match you with the right creators nearby.',
                  style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                ),

                const SizedBox(height: OrbitSpacing.space20),

                // Style Preset Chips
                SizedBox(
                  height: OrbitSpacing.minTouchTarget,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _personas.length,
                    separatorBuilder: (_, __) => const SizedBox(width: OrbitSpacing.space8),
                    itemBuilder: (context, index) {
                      final p = _personas[index];
                      final isSelected = index == _selectedPersonaIndex;
                      final fg = isSelected ? palette.onAccent : palette.textPrimary;
                      return Material(
                        color: isSelected ? palette.accent : palette.surface,
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: () {
                            OrbitMotion.selectionChanged();
                            setState(() => _selectedPersonaIndex = index);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space16),
                            decoration: BoxDecoration(
                              borderRadius: OrbitRadius.pill,
                              border: !isSelected && palette.cardBorder != null
                                  ? Border.all(color: palette.cardBorder!, width: 1)
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(p['icon'] as IconData, size: 16, color: fg),
                                const SizedBox(width: OrbitSpacing.space8),
                                Text(
                                  p['name'] as String,
                                  style: (isSelected ? OrbitTypography.bodyBold : OrbitTypography.bodySemiBold).copyWith(
                                    color: fg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: OrbitSpacing.space20),

                OrbitCard(
                  padding: const EdgeInsets.all(OrbitSpacing.space20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Full name',
                        style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                      ),
                      const SizedBox(height: OrbitSpacing.space8),
                      TextField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        style: OrbitTypography.body.copyWith(color: palette.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: palette.surfaceContainerLowest,
                          hintText: 'Utkarsh Sharma',
                          prefixIcon: Icon(LucideIcons.user, size: 18, color: palette.textSecondary),
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.space16),
                      Text(
                        'Phone number',
                        style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                      ),
                      const SizedBox(height: OrbitSpacing.space8),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        style: OrbitTypography.body.copyWith(color: palette.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: palette.surfaceContainerLowest,
                          hintText: '+91 9876543210',
                          prefixIcon: Icon(LucideIcons.phone, size: 18, color: palette.textSecondary),
                        ),
                      ),
                      const SizedBox(height: OrbitSpacing.space16),
                      Text(
                        'Default shoot address',
                        style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                      ),
                      const SizedBox(height: OrbitSpacing.space8),
                      TextField(
                        controller: _addressController,
                        maxLines: 2,
                        style: OrbitTypography.body.copyWith(color: palette.textPrimary),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: palette.surfaceContainerLowest,
                          hintText: 'Area or landmark',
                          prefixIcon: Icon(LucideIcons.mapPin, size: 18, color: palette.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),

                if (_error != null) ...[
                  const SizedBox(height: OrbitSpacing.space12),
                  Container(
                    padding: const EdgeInsets.all(OrbitSpacing.space12),
                    decoration: BoxDecoration(
                      color: palette.dangerSurface,
                      borderRadius: OrbitRadius.input,
                    ),
                    child: Text(
                      _error!,
                      style: OrbitTypography.captionSemiBold.copyWith(color: palette.danger),
                    ),
                  ),
                ],

                const SizedBox(height: OrbitSpacing.space24),

                OrbitPrimaryButton(
                  label: 'Save & continue',
                  icon: LucideIcons.arrowRight,
                  isLoading: _isLoading,
                  onPressed: _isLoading ? null : _submitInfo,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

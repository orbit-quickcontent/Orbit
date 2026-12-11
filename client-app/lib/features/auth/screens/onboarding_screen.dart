import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _onboardingData = const [
    {
      'title': 'Creator at your door',
      'caption': 'Arrives in 15 mins · Same-day edit',
      'description': 'Book vetted local creators on demand and receive color-graded reels on the very same day.',
      'icon': LucideIcons.zap,
    },
    {
      'title': 'Certified creators',
      'caption': 'Matched to your shoot style',
      'description': 'Connect immediately with experienced shooters across fashion, food, fitness, real estate, and products.',
      'icon': LucideIcons.shieldCheck,
    },
    {
      'title': 'Studio finish',
      'caption': 'Ready to post on reels',
      'description': 'Every package includes framing, lighting direction, licensed music, and clean color grading.',
      'icon': LucideIcons.clapperboard,
    },
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.sidePadding,
                  vertical: OrbitSpacing.space12,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: palette.accent,
                          ),
                          child: Icon(LucideIcons.video, color: palette.onAccent, size: 16),
                        ),
                        const SizedBox(width: OrbitSpacing.space8),
                        Text(
                          'Orbit',
                          style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: Text(
                        'Skip',
                        style: OrbitTypography.bodySemiBold.copyWith(color: palette.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  itemCount: _onboardingData.length,
                  itemBuilder: (context, index) {
                    final data = _onboardingData[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 108,
                            height: 108,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: palette.surface,
                              border: palette.cardBorder != null
                                  ? Border.all(color: palette.cardBorder!, width: 1)
                                  : null,
                              boxShadow: palette.cardShadow,
                            ),
                            child: Icon(
                              data['icon'] as IconData,
                              size: 44,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.space32),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: OrbitSpacing.space12,
                              vertical: OrbitSpacing.space4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surfaceMuted,
                              borderRadius: OrbitRadius.pill,
                            ),
                            child: Text(
                              data['caption'] as String,
                              style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                            ),
                          ),
                          const SizedBox(height: OrbitSpacing.space12),
                          Text(
                            data['title'] as String,
                            style: OrbitTypography.headline.copyWith(color: palette.textPrimary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: OrbitSpacing.space12),
                          Text(
                            data['description'] as String,
                            style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _onboardingData.length,
                  (index) => AnimatedContainer(
                    duration: OrbitMotion.button,
                    margin: const EdgeInsets.symmetric(horizontal: OrbitSpacing.space4),
                    height: 6,
                    width: _currentPage == index ? 24 : 6,
                    decoration: BoxDecoration(
                      color: _currentPage == index ? palette.accent : palette.surfaceHighlight,
                      borderRadius: OrbitRadius.pill,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: OrbitSpacing.space24),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sidePadding),
                child: OrbitPrimaryButton(
                  label: _currentPage == _onboardingData.length - 1 ? 'Get started' : 'Next',
                  icon: LucideIcons.arrowRight,
                  onPressed: () {
                    if (_currentPage == _onboardingData.length - 1) {
                      context.go('/login');
                    } else {
                      _pageController.nextPage(
                        duration: OrbitMotion.transition,
                        curve: OrbitMotion.standard,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: OrbitSpacing.space24),
            ],
          ),
        ),
      ),
    );
  }
}

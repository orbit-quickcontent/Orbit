import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_loading.dart';

class SampleReelItem {
  final String id;
  final String title;
  final String category;
  final String duration;
  final String views;
  final double rating;
  final String creatorName;
  final String imageAsset;

  const SampleReelItem({
    required this.id,
    required this.title,
    required this.category,
    required this.duration,
    required this.views,
    required this.rating,
    required this.creatorName,
    required this.imageAsset,
  });
}

const List<SampleReelItem> defaultSampleReels = [
  SampleReelItem(
    id: 'reel_1',
    title: 'Summer Fashion & Streetwear',
    category: 'Fashion & Style',
    duration: '0:30',
    views: '18.4K',
    rating: 4.9,
    creatorName: 'Arjun K. (Pro Creator)',
    imageAsset: 'assets/images/reel_fashion.jpg',
  ),
  SampleReelItem(
    id: 'reel_2',
    title: 'Artisan Cafe & Gourmet Brew',
    category: 'Food & Dining',
    duration: '0:45',
    views: '24.1K',
    rating: 5.0,
    creatorName: 'Neha S. (Food Cinematographer)',
    imageAsset: 'assets/images/reel_food.jpg',
  ),
  SampleReelItem(
    id: 'reel_3',
    title: 'High-Energy HIIT & Gym Promo',
    category: 'Fitness & Sports',
    duration: '0:35',
    views: '31.2K',
    rating: 4.9,
    creatorName: 'Vikram R. (Action Filmmaker)',
    imageAsset: 'assets/images/reel_fitness.jpg',
  ),
  SampleReelItem(
    id: 'reel_4',
    title: 'Luxury Property & Architecture',
    category: 'Real Estate',
    duration: '0:60',
    views: '15.8K',
    rating: 4.8,
    creatorName: 'Rohan D. (Drone & Arch)',
    imageAsset: 'assets/images/reel_realestate.jpg',
  ),
  SampleReelItem(
    id: 'reel_5',
    title: 'Minimalist Tech Unboxing 4K',
    category: 'Tech & Products',
    duration: '0:40',
    views: '42.0K',
    rating: 5.0,
    creatorName: 'Priya M. (Product Specialist)',
    imageAsset: 'assets/images/reel_tech.jpg',
  ),
];

/// Existing categories derived directly from the showcase catalogue.
List<String> get defaultReelCategories => [
      'All',
      ...defaultSampleReels.map((r) => r.category),
    ];

class OrbitReelShowcaseCarousel extends StatelessWidget {
  final List<SampleReelItem> reels;
  final bool isLoading;
  final VoidCallback? onBookNow;

  const OrbitReelShowcaseCarousel({
    super.key,
    this.reels = defaultSampleReels,
    this.isLoading = false,
    this.onBookNow,
  });

  void _openReelModal(BuildContext context, SampleReelItem reel) {
    OrbitMotion.lightTap();
    final palette = OrbitPalette.of(context);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor: palette.isDark ? palette.surfaceElevated : palette.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(OrbitRadius.r20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: OrbitSpacing.sidePadding,
            right: OrbitSpacing.sidePadding,
            top: OrbitSpacing.space12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + OrbitSpacing.space24,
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
                      color: palette.borderMedium,
                      borderRadius: OrbitRadius.pill,
                    ),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.space20),
                ClipRRect(
                  borderRadius: OrbitRadius.card,
                  child: SizedBox(
                    height: 260,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          reel.imageAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: palette.surfaceMuted,
                            child: Center(
                              child: Icon(
                                LucideIcons.film,
                                size: 32,
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Color(0x7304061B),
                              ],
                            ),
                          ),
                        ),
                        Center(
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: Color(0xCC04061B),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              LucideIcons.play,
                              size: 22,
                              color: palette.textOnDark,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: OrbitSpacing.space12,
                          left: OrbitSpacing.space12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: OrbitSpacing.space12,
                              vertical: OrbitSpacing.space4,
                            ),
                            decoration: const BoxDecoration(
                              color: Color(0xCC04061B),
                              borderRadius: OrbitRadius.pill,
                            ),
                            child: Text(
                              '${reel.category} · ${reel.duration}',
                              style: OrbitTypography.captionSemiBold.copyWith(
                                color: palette.textOnDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: OrbitSpacing.space20),
                Text(
                  reel.title,
                  style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space8),
                Row(
                  children: [
                    Icon(LucideIcons.star, size: 16, color: palette.textPrimary),
                    const SizedBox(width: OrbitSpacing.space4),
                    Expanded(
                      child: Text(
                        '${reel.rating} · Shot by ${reel.creatorName}',
                        style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.space24),
                OrbitPrimaryButton(
                  label: 'Book a shoot in this style',
                  icon: LucideIcons.video,
                  onPressed: () {
                    Navigator.pop(ctx);
                    onBookNow?.call();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);

    if (isLoading) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sidePadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(
            3,
            (index) => Padding(
              padding: EdgeInsets.only(right: index < 2 ? OrbitSpacing.cardGap : 0),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  OrbitLoadingSkeleton(width: 152, height: 270, borderRadius: OrbitRadius.r20),
                  SizedBox(height: OrbitSpacing.space8),
                  OrbitLoadingSkeleton(width: 96, height: 12, borderRadius: 6),
                  SizedBox(height: OrbitSpacing.space4),
                  OrbitLoadingSkeleton(width: 136, height: 16, borderRadius: 6),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (reels.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sidePadding),
        child: OrbitCard(
          padding: const EdgeInsets.all(OrbitSpacing.space24),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              'No reels in this category yet.',
              style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    const double cardWidth = 152;
    const double thumbHeight = cardWidth * 16 / 9; // 9:16 portrait ratio

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: OrbitSpacing.sidePadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(reels.length, (index) {
          final reel = reels[index];
          return Padding(
            padding: EdgeInsets.only(right: index < reels.length - 1 ? OrbitSpacing.cardGap : 0),
            child: SizedBox(
              width: cardWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 9:16 video thumbnail
                  ClipRRect(
                    borderRadius: OrbitRadius.card,
                    child: SizedBox(
                      width: cardWidth,
                      height: thumbHeight,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            reel.imageAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: palette.surfaceMuted,
                              child: Center(
                                child: Icon(
                                  LucideIcons.film,
                                  size: 28,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ),
                          ),
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 64,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Color(0x9904061B)],
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                color: Color(0xB304061B),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                LucideIcons.play,
                                color: palette.textOnDark,
                                size: 16,
                              ),
                            ),
                          ),
                          Positioned(
                            left: OrbitSpacing.space8,
                            right: OrbitSpacing.space8,
                            bottom: OrbitSpacing.space8,
                            child: Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              runSpacing: OrbitSpacing.space4,
                              spacing: OrbitSpacing.space4,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.space8,
                                    vertical: OrbitSpacing.space4,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Color(0xCC04061B),
                                    borderRadius: OrbitRadius.pill,
                                  ),
                                  child: Text(
                                    reel.duration,
                                    style: OrbitTypography.captionSemiBold.copyWith(
                                      color: palette.textOnDark,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: OrbitSpacing.space8,
                                    vertical: OrbitSpacing.space4,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Color(0xCC04061B),
                                    borderRadius: OrbitRadius.pill,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        LucideIcons.star,
                                        size: 12,
                                        color: palette.textOnDark,
                                      ),
                                      const SizedBox(width: OrbitSpacing.space4),
                                      Text(
                                        '${reel.rating}',
                                        style: OrbitTypography.captionSemiBold.copyWith(
                                          color: palette.textOnDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _openReelModal(context, reel),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: OrbitSpacing.space8),
                  Text(
                    reel.category,
                    style: OrbitTypography.captionSemiBold.copyWith(color: palette.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reel.title,
                    style: OrbitTypography.bodySemiBold.copyWith(color: palette.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

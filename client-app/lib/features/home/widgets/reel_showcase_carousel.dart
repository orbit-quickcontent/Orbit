import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_button.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_loading.dart';

class SampleReelItem {
  final String id;
  final String title;
  final String category;
  final String duration;
  final double? rating;
  final String creatorName;
  final String? imageAsset;
  final String? thumbnailUrl;
  final String? videoUrl;

  const SampleReelItem({
    required this.id,
    required this.title,
    required this.category,
    required this.duration,
    this.rating,
    required this.creatorName,
    this.imageAsset,
    this.thumbnailUrl,
    this.videoUrl,
  });

  factory SampleReelItem.fromJson(Map<String, dynamic> json) {
    final rawRating = json['rating'];
    return SampleReelItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Delivered Reel',
      category: json['category']?.toString() ?? 'Reels',
      duration: json['duration']?.toString() ?? '0:45',
      rating: rawRating is num && rawRating > 0 ? rawRating.toDouble() : null,
      creatorName: json['creatorName']?.toString() ?? 'Verified Creator',
      imageAsset: json['imageAsset']?.toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      videoUrl: json['videoUrl']?.toString(),
    );
  }
}

const List<SampleReelItem> defaultSampleReels = [];

List<String> get defaultReelCategories => const ['All'];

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

  Widget _buildReelBackdrop(SampleReelItem reel, OrbitPalette palette) {
    Widget fallback() => Container(
          color: palette.surfaceMuted,
          child: Center(
            child: Icon(
              LucideIcons.film,
              size: 28,
              color: palette.textSecondary,
            ),
          ),
        );

    if (reel.thumbnailUrl != null && reel.thumbnailUrl!.isNotEmpty) {
      return Image.network(
        reel.thumbnailUrl!,
        fit: BoxFit.cover,
        cacheWidth: 720,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }
    if (reel.imageAsset != null && reel.imageAsset!.isNotEmpty) {
      return Image.asset(
        reel.imageAsset!,
        fit: BoxFit.cover,
        cacheWidth: 720,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, __, ___) => fallback(),
      );
    }
    return fallback();
  }

  Future<void> _openVideoUrl(String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return;
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri != null && (uri.isScheme('http') || uri.isScheme('https'))) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openReelModal(BuildContext context, SampleReelItem reel) {
    OrbitMotion.lightTap();
    final palette = OrbitPalette.of(context);

    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      backgroundColor:
          palette.isDark ? palette.surfaceElevated : palette.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(OrbitRadius.r20)),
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
                        _buildReelBackdrop(reel, palette),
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
                  style: OrbitTypography.sectionTitle
                      .copyWith(color: palette.textPrimary),
                ),
                const SizedBox(height: OrbitSpacing.space8),
                Row(
                  children: [
                    if (reel.rating != null) ...[
                      Icon(LucideIcons.star,
                          size: 16, color: palette.textPrimary),
                      const SizedBox(width: OrbitSpacing.space4),
                    ],
                    Expanded(
                      child: Text(
                        reel.rating != null
                            ? '${reel.rating!.toStringAsFixed(1)} · Shot by ${reel.creatorName}'
                            : 'Shot by ${reel.creatorName}',
                        style: OrbitTypography.bodySecondary
                            .copyWith(color: palette.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: OrbitSpacing.space24),
                if (reel.videoUrl != null && reel.videoUrl!.isNotEmpty) ...[
                  OrbitSecondaryButton(
                    label: 'Watch reel',
                    icon: LucideIcons.play,
                    onPressed: () => _openVideoUrl(reel.videoUrl),
                  ),
                  const SizedBox(height: OrbitSpacing.space12),
                ],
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
        padding:
            const EdgeInsets.symmetric(horizontal: OrbitSpacing.sidePadding),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: List.generate(
            3,
            (index) => Padding(
              padding:
                  EdgeInsets.only(right: index < 2 ? OrbitSpacing.cardGap : 0),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  OrbitLoadingSkeleton(
                      width: 152, height: 270, borderRadius: OrbitRadius.r20),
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
        padding:
            const EdgeInsets.symmetric(horizontal: OrbitSpacing.sidePadding),
        child: OrbitCard(
          padding: const EdgeInsets.all(OrbitSpacing.space24),
          child: SizedBox(
            width: double.infinity,
            child: Text(
              reels.isEmpty
                  ? 'Delivered reels from shoots near you will appear here.'
                  : 'No reels in this category yet.',
              style: OrbitTypography.bodySecondary
                  .copyWith(color: palette.textSecondary),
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
            padding: EdgeInsets.only(
                right: index < reels.length - 1 ? OrbitSpacing.cardGap : 0),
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
                          _buildReelBackdrop(reel, palette),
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
                                  colors: [
                                    Colors.transparent,
                                    Color(0x9904061B)
                                  ],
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
                                    style: OrbitTypography.captionSemiBold
                                        .copyWith(
                                      color: palette.textOnDark,
                                    ),
                                  ),
                                ),
                                if (reel.rating != null)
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
                                        const SizedBox(
                                            width: OrbitSpacing.space4),
                                        Text(
                                          reel.rating!.toStringAsFixed(1),
                                          style: OrbitTypography.captionSemiBold
                                              .copyWith(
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
                    style: OrbitTypography.captionSemiBold
                        .copyWith(color: palette.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    reel.title,
                    style: OrbitTypography.bodySemiBold
                        .copyWith(color: palette.textPrimary),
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

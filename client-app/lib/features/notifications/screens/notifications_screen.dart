import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/orbit_theme.dart';
import '../../../shared/widgets/orbit_card.dart';
import '../../../shared/widgets/orbit_empty_state.dart';
import '../../../shared/widgets/orbit_loading.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    }
    try {
      final res = await apiClient.get('/notifications');
      if (!mounted) return;
      setState(() {
        _notifications = List<Map<String, dynamic>>.from(res.data ?? []);
        _isLoading = false;
        _hasError = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = _notifications.isEmpty;
        });
      }
    }
  }

  Future<void> _markAllRead() async {
    try {
      await apiClient.patch('/notifications/read-all');
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final bottomBarClearance = 124 + MediaQuery.paddingOf(context).bottom;
    final canGoBack = GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          automaticallyImplyLeading: false,
          leading: canGoBack
              ? IconButton(
                  icon: Icon(LucideIcons.arrowLeft, size: 20, color: palette.textPrimary),
                  onPressed: () {
                    if (GoRouter.maybeOf(context)?.canPop() == true) {
                      context.pop();
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                )
              : null,
          title: Text(
            'Notifications',
            style: OrbitTypography.sectionTitle.copyWith(color: palette.textPrimary),
          ),
          actions: [
            if (_notifications.isNotEmpty)
              TextButton(
                onPressed: _markAllRead,
                child: Text(
                  'Mark all read',
                  style: OrbitTypography.bodySemiBold.copyWith(color: palette.textSecondary),
                ),
              ),
          ],
        ),
        body: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: _load,
            color: palette.accent,
            backgroundColor: palette.surface,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                OrbitSpacing.sidePadding,
                OrbitSpacing.space12,
                OrbitSpacing.sidePadding,
                bottomBarClearance,
              ),
              children: [
                if (_isLoading) ...[
                  const OrbitLoadingCard(height: 80),
                  const OrbitLoadingCard(height: 80),
                ] else if (_hasError) ...[
                  OrbitErrorState(
                    title: 'Couldn\'t load alerts',
                    description: 'Check your connection and try again.',
                    onRetry: _load,
                  ),
                ] else if (_notifications.isEmpty) ...[
                  OrbitEmptyState(
                    icon: LucideIcons.bell,
                    title: 'No notifications yet',
                    description: 'Creator arrival alerts and edit updates will show up here.',
                    ctaLabel: 'Explore packages',
                    onCtaPressed: () => context.push('/packages'),
                  ),
                ] else ...[
                  ..._notifications.map((n) {
                    final isRead = n['isRead'] == true;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: OrbitSpacing.cardGap),
                      child: OrbitCard(
                        padding: const EdgeInsets.all(OrbitSpacing.space16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              margin: const EdgeInsets.only(top: 5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isRead ? palette.surfaceHighlight : palette.accent,
                              ),
                            ),
                            const SizedBox(width: OrbitSpacing.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    n['title']?.toString() ?? 'Update',
                                    style: (isRead ? OrbitTypography.bodySemiBold : OrbitTypography.bodyBold).copyWith(
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: OrbitSpacing.space4),
                                  Text(
                                    n['body']?.toString() ?? '',
                                    style: OrbitTypography.bodySecondary.copyWith(color: palette.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

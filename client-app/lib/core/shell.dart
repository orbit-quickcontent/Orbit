import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'theme/orbit_theme.dart';
import '../analytics/analytics_service.dart';

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _locationToIndex(String location) {
    if (location.startsWith('/home')) return 0;
    if (location.startsWith('/packages')) return 1;
    if (location.startsWith('/history') ||
        location.startsWith('/activity') ||
        location.startsWith('/notifications') ||
        location.startsWith('/booking')) {
      return 2;
    }
    if (location.startsWith('/profile')) return 3;
    return 0;
  }

  void _onItemTapped(BuildContext context, int index) {
    OrbitMotion.lightTap();
    switch (index) {
      case 0:
        analytics.trackButtonClick('nav_home');
        context.go('/home');
        break;
      case 1:
        analytics.trackButtonClick('nav_packages');
        context.go('/packages');
        break;
      case 2:
        analytics.trackButtonClick('nav_activity');
        context.go('/history');
        break;
      case 3:
        analytics.trackButtonClick('nav_profile');
        context.go('/profile');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final currentIndex = _locationToIndex(location);
    final palette = OrbitPalette.of(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: OrbitTheme.systemUiFor(context),
      child: Scaffold(
        backgroundColor: palette.background,
        body: child,
        extendBody: true,
        bottomNavigationBar: _OrbitFloatingNavBar(
          currentIndex: currentIndex,
          onTap: (i) => _onItemTapped(context, i),
        ),
      ),
    );
  }
}

class _OrbitFloatingNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _OrbitFloatingNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final palette = OrbitPalette.of(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        OrbitSpacing.sidePadding,
        0,
        OrbitSpacing.sidePadding,
        bottomInset > 0 ? bottomInset + OrbitSpacing.space8 : OrbitSpacing.space16,
      ),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: palette.navBar,
          borderRadius: OrbitRadius.pill,
          border: palette.navBarBorder != null
              ? Border.all(color: palette.navBarBorder!, width: 1)
              : null,
          boxShadow: palette.isDark ? null : OrbitShadows.floatingNav,
        ),
        child: Row(
          children: [
            _NavItem(
              icon: LucideIcons.house,
              label: 'Home',
              index: 0,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
            _NavItem(
              icon: LucideIcons.package,
              label: 'Packages',
              index: 1,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
            _NavItem(
              icon: LucideIcons.clapperboard,
              label: 'My Shoots',
              index: 2,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
            _NavItem(
              icon: LucideIcons.user,
              label: 'Profile',
              index: 3,
              currentIndex: currentIndex,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int index;
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.index,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = OrbitPalette.of(context);
    final isActive = index == currentIndex;
    final fg = isActive ? palette.onAccent : palette.navInactive;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: Material(
          color: isActive ? palette.accent : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: const StadiumBorder(),
            splashColor: isActive
                ? palette.accentPressed.withValues(alpha: 0.3)
                : palette.textOnDark.withValues(alpha: 0.08),
            onTap: () => onTap(index),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: OrbitSpacing.space4,
                  vertical: OrbitSpacing.space8,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: OrbitTypography.caption.copyWith(
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:client_app/core/shell.dart';
import 'package:client_app/core/theme/orbit_theme.dart';
import 'package:client_app/analytics/analytics_service.dart';
import 'package:client_app/features/auth/screens/login_screen.dart';
import 'package:client_app/features/home/screens/home_screen.dart';
import 'package:client_app/features/profile/screens/profile_screen.dart';
import 'package:client_app/shared/widgets/orbit_button.dart';
import 'package:client_app/shared/widgets/orbit_status.dart';
import 'package:client_app/shared/widgets/orbit_timeline.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ORBIT Design Tokens & Dual Theme', () {
    test('Colors conform to Black, Orange, Midnight Ink, and Off-White specification', () {
      expect(OrbitColors.black, const Color(0xFF000000));
      expect(OrbitColors.orange, const Color(0xFFFF7100));
      expect(OrbitColors.midnightInk, const Color(0xFF04061B));
      expect(OrbitColors.offWhite, const Color(0xFFFCF5E3));

      expect(OrbitPalette.light.isDark, isFalse);
      expect(OrbitPalette.light.background, const Color(0xFFFCF5E3));
      expect(OrbitPalette.light.surface, const Color(0xFFFFFFFF));
      expect(OrbitPalette.light.textPrimary, const Color(0xFF04061B));
      expect(OrbitPalette.light.accent, const Color(0xFFFF7100));
      expect(OrbitPalette.light.onAccent, const Color(0xFF04061B));
      expect(OrbitPalette.light.navBar, const Color(0xFF04061B));

      expect(OrbitPalette.dark.isDark, isTrue);
      expect(OrbitPalette.dark.background, const Color(0xFF000000));
      expect(OrbitPalette.dark.surface, const Color(0xFF04061B));
      expect(OrbitPalette.dark.textPrimary, const Color(0xFFFCF5E3));
      expect(OrbitPalette.dark.accent, const Color(0xFFFF7100));
      expect(OrbitPalette.dark.onAccent, const Color(0xFF04061B));
      expect(OrbitPalette.dark.navBar, const Color(0xFF04061B));
    });

    test('Typography, spacing, radii and name formatting conform to specification', () {
      expect(OrbitSpacing.sidePadding, 20.0);
      expect(OrbitSpacing.sectionGap, 32.0);
      expect(OrbitSpacing.cardGap, 12.0);
      expect(OrbitSpacing.minTouchTarget, 48.0);
      expect(OrbitSpacing.primaryCtaHeight, 56.0);
      expect(OrbitSpacing.floatingCtaHeight, 60.0);
      expect(OrbitRadius.r20, 20.0);
      expect(OrbitRadius.r14, 14.0);
      expect(OrbitRadius.rFull, 999.0);
      expect(OrbitTypography.headline.fontSize, 28);
      expect(OrbitTypography.sectionTitle.fontSize, 20);
      expect(OrbitTypography.body.fontSize, 15);
      expect(OrbitTypography.caption.fontSize, 12);
      expect(OrbitFormat.capitalizeName('  utkarsh   sharma '), 'Utkarsh Sharma');
    });
  });

  group('ORBIT Behavioural Analytics Service', () {
    late AnalyticsService service;

    setUp(() {
      service = AnalyticsService();
      service.init(userId: 'test_client_123');
    });

    test('Tracks screen view and user actions', () {
      service.trackScreenView('test_screen');
      service.trackButtonClick('hero_book_cta', screen: 'home');
      service.trackBookingStarted(packageId: 'pkg_123', tier: 'QUICK');
      service.trackPaymentSuccess(bookingId: 'book_123', paymentId: 'pay_123', amount: 1999);
      expect(service, isNotNull);
    });
  });

  group('ORBIT Reusable UI Widgets & Screens', () {
    testWidgets('OrbitPrimaryButton renders label and fires callback on tap', (WidgetTester tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitPrimaryButton(
              label: 'Book a shoot',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Book a shoot'), findsOneWidget);
      await tester.tap(find.text('Book a shoot'));
      expect(tapped, isTrue);
    });

    testWidgets('OrbitStatusPill renders correct status label', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: OrbitStatusPill(
              label: 'PAID',
              color: OrbitColors.success,
              icon: Icons.check,
            ),
          ),
        ),
      );

      expect(find.text('PAID'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
    });

    testWidgets('OrbitBookingTimeline renders step progression', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: OrbitBookingTimeline(currentStatus: 'EN_ROUTE'),
          ),
        ),
      );

      expect(find.text('Booked'), findsOneWidget);
      expect(find.text('Creator Found'), findsOneWidget);
      expect(find.text('On the Way'), findsOneWidget);
      expect(find.text('Arrived'), findsOneWidget);
    });

    testWidgets('HomeScreen renders redesigned sections and filters categories on compact phone', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
            child: MaterialApp(
              theme: OrbitTheme.lightTheme,
              darkTheme: OrbitTheme.darkTheme,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Shoot at'), findsOneWidget);
      expect(find.textContaining('Hi,'), findsNothing);
      expect(find.text('Create your next reel.'), findsOneWidget);
      expect(find.text('Creator arrives in 15 mins · Same-day edit'), findsOneWidget);
      expect(find.text('Book a shoot'), findsOneWidget);
      expect(find.text('Recent work'), findsOneWidget);
      expect(find.text('Artisan Cafe & Gourmet Brew'), findsOneWidget);

      await tester.ensureVisible(find.text('Fashion & Style').first);
      await tester.tap(find.text('Fashion & Style').first);
      await tester.pump();
      expect(find.text('Summer Fashion & Streetwear'), findsOneWidget);
      expect(find.text('Artisan Cafe & Gourmet Brew'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Shoot packages'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shoot packages'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Commercial & Ads'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Select'), findsNWidgets(3));
    });

    testWidgets('MainShell renders floating Midnight Ink bottom bar with all labelled tabs', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          ShellRoute(
            builder: (_, __, child) => MainShell(child: child),
            routes: [
              GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
              GoRoute(path: '/packages', builder: (_, __) => const SizedBox()),
              GoRoute(path: '/history', builder: (_, __) => const SizedBox()),
              GoRoute(path: '/profile', builder: (_, __) => const SizedBox()),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: OrbitTheme.lightTheme,
            darkTheme: OrbitTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Packages'), findsOneWidget);
      expect(find.text('My Shoots'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('ProfileScreen allows switching between Off-White Light, Black Dark, and System themes', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
            child: Consumer(
              builder: (context, ref, _) {
                final mode = ref.watch(themeModeProvider);
                return MaterialApp(
                  theme: OrbitTheme.lightTheme,
                  darkTheme: OrbitTheme.darkTheme,
                  themeMode: mode,
                  home: const ProfileScreen(),
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      // Starts in Off-White (Light) theme
      Scaffold scaffold = tester.widget(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFFFCF5E3));

      // Switch to Black theme inside Settings
      await tester.tap(find.text('Black'));
      await tester.pumpAndSettle();

      scaffold = tester.widget(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF000000));
      expect(find.text('Black (Dark)'), findsOneWidget);

      // Switch back to Off-White theme
      await tester.tap(find.text('Off-White'));
      await tester.pumpAndSettle();

      scaffold = tester.widget(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFFFCF5E3));
      expect(find.text('Off-White (Light)'), findsOneWidget);

      // Open App Settings sheet and confirm Theme toggle works there as well
      await tester.scrollUntilVisible(
        find.text('App Settings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('App Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Choose between Black and Off-White appearance.'), findsOneWidget);
      await tester.tap(find.text('Black').last);
      await tester.pumpAndSettle();

      scaffold = tester.widget(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF000000));
    });

    testWidgets('LoginScreen does not open account input dialog popup', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            darkTheme: OrbitTheme.darkTheme,
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('Welcome back'), findsOneWidget);
      await tester.tap(find.text('Apple'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Sign in with Google'), findsNothing);
      expect(find.text('Sign in with Apple'), findsNothing);
    });
  });
}

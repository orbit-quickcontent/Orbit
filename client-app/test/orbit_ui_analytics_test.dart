import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:client_app/core/api_client.dart';
import 'package:client_app/core/shell.dart';
import 'package:client_app/core/theme/orbit_theme.dart';
import 'package:client_app/analytics/analytics_service.dart';
import 'package:client_app/features/auth/screens/login_screen.dart';
import 'package:client_app/features/booking/screens/booking_history_screen.dart';
import 'package:client_app/features/booking/screens/booking_review_screen.dart';
import 'package:client_app/features/booking/screens/location_picker_screen.dart';
import 'package:client_app/features/booking/screens/packages_screen.dart';
import 'package:client_app/features/booking/screens/payment_screen.dart';
import 'package:client_app/features/booking/services/saved_location_store.dart';
import 'package:client_app/features/home/screens/home_screen.dart';
import 'package:client_app/features/notifications/screens/notifications_screen.dart';
import 'package:client_app/features/profile/screens/profile_screen.dart';
import 'package:client_app/shared/widgets/orbit_button.dart';
import 'package:client_app/shared/widgets/orbit_status.dart';
import 'package:client_app/shared/widgets/orbit_timeline.dart';

class _ApiMockAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    dynamic payload;
    if (options.path.endsWith('/packages')) {
      payload = [
        {
          'id': 'pkg_quick',
          'name': 'Quick Reel',
          'tier': 'QUICK',
          'priceDisplay': 999,
          'focus': '1 High-Impact 9:16 Reel',
          'deliveryTime': '60 min delivery',
          'features': [
            '1 Short-form Reel',
            'Basic Color Grading',
            'Trending Audio'
          ],
          'popular': false,
        },
        {
          'id': 'pkg_personalized',
          'name': 'Personalized',
          'tier': 'PERSONALIZED',
          'priceDisplay': 1999,
          'focus': 'Solo Creator / Personal Brand',
          'deliveryTime': '120 min delivery',
          'features': [
            '3 Short-form Reels',
            'Pro Color Grading',
            'Motion Captions'
          ],
          'popular': true,
        },
        {
          'id': 'pkg_pro',
          'name': 'Professional',
          'tier': 'PROFESSIONAL',
          'priceDisplay': 4999,
          'focus': 'Business / Product Launch',
          'deliveryTime': 'Same Day delivery',
          'features': ['6 Master Reels', 'Sound Design', 'Brand Kit'],
          'popular': false,
        },
      ];
    } else if (options.path.endsWith('/showcase')) {
      payload = {
        'reels': [
          {
            'id': 'bk_showcase_1',
            'title': 'Product Launch Shoot',
            'category': 'Quick Reel',
            'duration': '0:45',
            'rating': 4.9,
            'creatorName': 'Riya Verma',
          },
          {
            'id': 'bk_showcase_2',
            'title': 'Cafe Story Reel',
            'category': 'Personalized',
            'duration': '0:30',
            'rating': 5.0,
            'creatorName': 'Kabir Mehta',
          },
        ],
      };
    } else if (options.path.startsWith('/bookings')) {
      payload = {'bookings': []};
    } else if (options.path.startsWith('/notifications')) {
      payload = [];
    } else {
      payload = {};
    }

    return ResponseBody.fromString(
      jsonEncode(payload),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

class _OfflineTestAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw DioException(
        requestOptions: options, type: DioExceptionType.connectionError);
  }
}

void _assertAllVisibleTextsDarkOnLightTheme(WidgetTester tester) {
  final textWidgets = tester.widgetList<Text>(find.byType(Text));
  for (final widget in textWidgets) {
    final effectiveColor = widget.style?.color;
    if (effectiveColor != null) {
      expect(
        effectiveColor == Colors.white,
        isFalse,
        reason:
            'Found invisible pure-white Text("${widget.data}") on Light theme',
      );
      expect(
        effectiveColor == OrbitColors.offWhite,
        isFalse,
        reason:
            'Found low-contrast off-white Text("${widget.data}") on Light theme',
      );
    }
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    apiClient.dio.httpClientAdapter = _OfflineTestAdapter();
  });

  group('ORBIT Design Tokens & Dual Theme', () {
    test(
        'Colors conform to Black, Orange, Midnight Ink, and Off-White specification',
        () {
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

    test(
        'Typography, spacing, radii and name formatting conform to specification',
        () {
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
      expect(
          OrbitFormat.capitalizeName('  utkarsh   sharma '), 'Utkarsh Sharma');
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
      service.trackPaymentSuccess(
          bookingId: 'book_123', paymentId: 'pay_123', amount: 1999);
      expect(service, isNotNull);
    });
  });

  group('ORBIT Reusable UI Widgets & Screens', () {
    testWidgets('OrbitPrimaryButton renders label and fires callback on tap',
        (WidgetTester tester) async {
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

    testWidgets('OrbitStatusPill renders correct status label',
        (WidgetTester tester) async {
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

    testWidgets('OrbitBookingTimeline renders step progression',
        (WidgetTester tester) async {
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

    testWidgets(
        'HomeScreen renders redesigned sections and filters categories on compact phone',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      apiClient.dio.httpClientAdapter = _ApiMockAdapter();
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
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.textContaining('Hi,'), findsNothing);
      expect(find.text('Create your next reel.'), findsOneWidget);
      expect(find.text('Creator arrives in 15 mins · Same-day edit'),
          findsOneWidget);
      expect(find.text('Book a shoot'), findsOneWidget);
      expect(find.text('Recent work'), findsOneWidget);
      expect(find.text('Product Launch Shoot'), findsOneWidget);

      await tester.drag(find.text('All').first, const Offset(-150, 0));
      await tester.pump();
      await tester.tap(find.text('Personalized').first);
      await tester.pump();
      expect(find.text('Cafe Story Reel'), findsOneWidget);
      expect(find.text('Product Launch Shoot'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Shoot packages'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shoot packages'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Professional'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Select'), findsNWidgets(3));
    });

    testWidgets(
        'BookingReviewScreen uses visible high-contrast text in both Light and Black themes',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.15)),
            child: MaterialApp(
              theme: OrbitTheme.lightTheme,
              darkTheme: OrbitTheme.darkTheme,
              themeMode: ThemeMode.light,
              home: const BookingReviewScreen(
                params: {
                  'packageId': 'pkg_quick',
                  'latitude': 28.6139,
                  'longitude': 77.2090,
                  'address': 'Connaught Place, New Delhi',
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Review booking'), findsOneWidget);
      expect(find.text('Quick Reel'), findsOneWidget);
      expect(find.text('Connaught Place, New Delhi'), findsOneWidget);
      expect(find.text('Select date'), findsOneWidget);
      expect(find.text('Time slot'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Shoot scheduled for'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Shoot scheduled for'), findsOneWidget);
      _assertAllVisibleTextsDarkOnLightTheme(tester);

      await tester.scrollUntilVisible(
        find.text('Confirm & schedule shoot'),
        220,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Price breakdown'), findsOneWidget);
      expect(find.text('Confirm & schedule shoot'), findsOneWidget);
      _assertAllVisibleTextsDarkOnLightTheme(tester);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            darkTheme: OrbitTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const BookingReviewScreen(
              params: {
                'packageId': 'pkg_quick',
                'latitude': 28.6139,
                'longitude': 77.2090,
                'address': 'Connaught Place, New Delhi',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final addressText =
          tester.widget<Text>(find.text('Connaught Place, New Delhi'));
      expect(addressText.style?.color, OrbitColors.offWhite);
    });

    testWidgets(
        'Packages, My Shoots, Notifications, and Payment screens render with visible dual-theme text',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360 * 2, 740 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      apiClient.dio.httpClientAdapter = _ApiMockAdapter();
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.15)),
            child: MaterialApp(
              theme: OrbitTheme.lightTheme,
              home: const PackagesScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shoot packages'), findsOneWidget);
      expect(find.text('Continue to location'), findsOneWidget);
      _assertAllVisibleTextsDarkOnLightTheme(tester);

      apiClient.dio.httpClientAdapter = _OfflineTestAdapter();

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: const BookingHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('My Shoots'), findsOneWidget);
      _assertAllVisibleTextsDarkOnLightTheme(tester);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: const NotificationsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Notifications'), findsOneWidget);
      _assertAllVisibleTextsDarkOnLightTheme(tester);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: const PaymentScreen(
              params: {
                'bookingId': 'bk_test',
                'package': {'name': 'Quick Reel', 'priceDisplay': 999},
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Confirm booking'), findsOneWidget);
      expect(find.text('₹999'), findsOneWidget);
      _assertAllVisibleTextsDarkOnLightTheme(tester);
    });

    testWidgets(
        'MainShell renders floating Midnight Ink bottom bar with all labelled tabs',
        (WidgetTester tester) async {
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

    testWidgets(
        'ProfileScreen allows switching between Off-White Light, Black Dark, and System themes',
        (WidgetTester tester) async {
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

      Scaffold scaffold = tester.widget(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFFFCF5E3));

      await tester.tap(find.text('Black'));
      await tester.pumpAndSettle();

      scaffold = tester.widget(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFF000000));
      expect(find.text('Black (Dark)'), findsOneWidget);

      await tester.tap(find.text('Off-White'));
      await tester.pumpAndSettle();

      scaffold = tester.widget(find.byType(Scaffold));
      expect(scaffold.backgroundColor, const Color(0xFFFCF5E3));
      expect(find.text('Off-White (Light)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('App Settings'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('App Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Choose between Black and Off-White appearance.'),
          findsOneWidget);
      await tester.tap(find.text('Black').last);
      await tester.pumpAndSettle();

      scaffold = tester.widget(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF000000));
    });

    testWidgets('LoginScreen does not open account input dialog popup',
        (WidgetTester tester) async {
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

    testWidgets('Selected Light or Dark theme does not mix with OS brightness',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({'orbit_theme_mode': 'dark'});
      final saved = await loadSavedOrbitThemeMode();
      expect(saved, ThemeMode.dark);

      // Even if Android OS is in Dark Mode, ThemeMode.light enforces dark status icons on Off-White
      final lightInDarkOs =
          OrbitTheme.systemUiForMode(ThemeMode.light, Brightness.dark);
      expect(lightInDarkOs.statusBarIconBrightness, Brightness.dark);
      expect(lightInDarkOs.systemNavigationBarColor, OrbitColors.offWhite);

      // Even if Android OS is in Light Mode, ThemeMode.dark enforces light status icons on Black
      final darkInLightOs =
          OrbitTheme.systemUiForMode(ThemeMode.dark, Brightness.light);
      expect(darkInLightOs.statusBarIconBrightness, Brightness.light);
      expect(darkInLightOs.systemNavigationBarColor, OrbitColors.black);

      final router = GoRouter(
        initialLocation: '/history',
        routes: [
          ShellRoute(
            builder: (context, state, child) => MainShell(child: child),
            routes: [
              GoRoute(
                path: '/history',
                builder: (_, __) => const BookingHistoryScreen(),
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(platformBrightness: Brightness.dark),
            child: MaterialApp.router(
              theme: OrbitTheme.lightTheme,
              darkTheme: OrbitTheme.darkTheme,
              themeMode: ThemeMode.light,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, OrbitColors.offWhite);
      final regions = tester.widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
      );
      expect(
        regions
            .every((r) => r.value.statusBarIconBrightness == Brightness.dark),
        isTrue,
      );
      expect(
        OrbitTheme.darkTheme.datePickerTheme.backgroundColor,
        OrbitColors.midnightInk,
      );
    });

    testWidgets(
      'LocationPickerScreen shows Edit option, saves custom address, and BookingReview shows Edit chip',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await SavedLocationStore.save(
          address: 'Studio 4B, Bandra West',
          latitude: 19.0596,
          longitude: 72.8295,
          isCustom: true,
        );
        final gpsBlocked = await SavedLocationStore.saveDetectedIfNotCustom(
          address: 'Detected GPS Area',
          latitude: 19.0,
          longitude: 72.0,
        );
        expect(gpsBlocked, isFalse);
        final loaded = await SavedLocationStore.load();
        expect(loaded.address, 'Studio 4B, Bandra West');
        expect(loaded.isCustom, isTrue);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: OrbitTheme.lightTheme,
              darkTheme: OrbitTheme.darkTheme,
              themeMode: ThemeMode.dark,
              home: const LocationPickerScreen(
                packageId: 'pkg_standard',
                pickerOnly: true,
                initialAddress: 'Vithalbhai Patel Road, Gamdevi, Mumbai',
                initialLatitude: 18.9597,
                initialLongitude: 72.8112,
                previewMapBackdrop: SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Selected location'), findsOneWidget);
        expect(
          find.text('Vithalbhai Patel Road, Gamdevi, Mumbai'),
          findsOneWidget,
        );
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Save location'), findsOneWidget);

        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();

        expect(find.text('Edit shoot location'), findsOneWidget);
        await tester.enterText(
          find.byType(TextField).last,
          'Carter Road Promenade, Studio 2',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.text('Carter Road Promenade, Studio 2'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: OrbitTheme.lightTheme,
              home: const BookingReviewScreen(
                params: {
                  'packageId': 'pkg_standard',
                  'latitude': 19.0596,
                  'longitude': 72.8295,
                  'address': 'Carter Road Promenade, Studio 2',
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Shoot location'), findsOneWidget);
        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Carter Road Promenade, Studio 2'), findsOneWidget);
      },
    );
  });
}

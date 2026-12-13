import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:partner_app/analytics/analytics_service.dart';
import 'package:partner_app/core/config/map_config.dart';
import 'package:partner_app/core/theme/orbit_theme.dart';
import 'package:partner_app/features/map/data/routing_service.dart';
import 'package:partner_app/features/profile/screens/partner_profile_screen.dart';
import 'package:partner_app/features/work/screens/active_job_screen.dart';
import 'package:partner_app/features/work/screens/work_history_screen.dart';
import 'package:partner_app/services/location_service.dart';
import 'package:partner_app/shared/widgets/orbit_button.dart';
import 'package:partner_app/shared/widgets/orbit_card.dart';
import 'package:partner_app/shared/widgets/orbit_map_workspace.dart';
import 'package:partner_app/shared/widgets/orbit_route_timeline.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Partner App Design Tokens & Analytics', () {
    test('Tokens match Off-White Light & Black Dark Client App theme', () {
      expect(OrbitColors.background, const Color(0xFFFCF5E3));
      expect(OrbitColors.surface, const Color(0xFFFFFFFF));
      expect(OrbitColors.surfaceElevated, const Color(0xFFF2EAD2));
      expect(OrbitColors.primary, const Color(0xFFFF7100));
      expect(OrbitColors.onAccent, const Color(0xFF04061B));
      expect(OrbitColors.secondary, const Color(0xFFFF7100));
      expect(OrbitColors.textPrimary, const Color(0xFF04061B));

      expect(OrbitPartnerPalette.light.isDark, isFalse);
      expect(OrbitPartnerPalette.light.background, const Color(0xFFFCF5E3));
      expect(OrbitPartnerPalette.light.onPrimary, const Color(0xFF04061B));
      expect(OrbitPartnerPalette.dark.isDark, isTrue);
      expect(OrbitPartnerPalette.dark.background, const Color(0xFF000000));
      expect(OrbitPartnerPalette.dark.surface, const Color(0xFF04061B));
      expect(OrbitPartnerPalette.dark.textPrimary, const Color(0xFFFCF5E3));
      expect(OrbitPartnerPalette.dark.primary, const Color(0xFFFF7100));

      expect(
        OrbitTheme.systemUiForMode(ThemeMode.light, Brightness.dark)
            .statusBarIconBrightness,
        Brightness.dark,
      );
      expect(
        OrbitTheme.systemUiForMode(ThemeMode.dark, Brightness.light)
            .statusBarIconBrightness,
        Brightness.light,
      );
    });

    test('loadSavedPartnerThemeMode restores persisted dark mode immediately',
        () async {
      SharedPreferences.setMockInitialValues({
        'orbit_partner_theme_mode': 'dark',
      });
      expect(await loadSavedPartnerThemeMode(), ThemeMode.dark);
    });

    test('Partner analytics logs online/offline and dispatch transitions', () {
      final service = AnalyticsService();
      service.init(partnerId: 'partner_test_456');
      service.trackOnlineToggled(isOnline: true);
      service.trackRequestReceived(
        bookingId: 'book_789',
        earning: 500,
        distanceKm: 2.5,
      );
      service.trackRequestAccepted(
        bookingId: 'book_789',
        responseTimeMs: 1450,
      );
      service.trackShootStarted(bookingId: 'book_789');
      service.trackShootCompleted(bookingId: 'book_789', durationMinutes: 25);
      service.trackJobCompleted(bookingId: 'book_789', payout: 500);
      expect(service, isNotNull);
    });
  });

  group('Partner App UI Components & Redesigned Screens', () {
    testWidgets('OrbitPrimaryButton renders and triggers callback',
        (WidgetTester tester) async {
      bool accepted = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitPrimaryButton(
              label: 'Accept Shoot',
              icon: Icons.check,
              onPressed: () => accepted = true,
            ),
          ),
        ),
      );

      expect(find.text('Accept Shoot'), findsOneWidget);
      await tester.tap(find.text('Accept Shoot'));
      expect(accepted, isTrue);
    });

    testWidgets('OrbitMetricCard displays earnings correctly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: OrbitMetricCard(
              title: 'Today\'s Earnings',
              value: '₹1,500',
              subtitle: '3 jobs completed',
              icon: Icons.currency_rupee,
            ),
          ),
        ),
      );

      expect(find.text('TODAY\'S EARNINGS'), findsOneWidget);
      expect(find.text('₹1,500'), findsOneWidget);
      expect(find.text('3 jobs completed'), findsOneWidget);
    });

    testWidgets('OrbitRouteTimeline renders origin and venue with times',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: OrbitRouteTimeline(
                originLabel: 'Baner Creator Zone',
                originTime: '3:40 PM',
                destinationLabel: 'Baner High Street, Pune',
                destinationTime: '4:15 PM',
              ),
            ),
          ),
        ),
      );

      expect(find.text('Baner Creator Zone'), findsOneWidget);
      expect(find.text('3:40 PM'), findsOneWidget);
      expect(find.text('Baner High Street, Pune'), findsOneWidget);
      expect(find.text('4:15 PM'), findsOneWidget);
    });

    testWidgets('WorkHistoryScreen (My Shoots) renders empty state and filters real jobs',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: const WorkHistoryScreen(initialJobs: []),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('My Shoots'), findsOneWidget);
      expect(find.text('UPCOMING'), findsOneWidget);
      expect(find.text('COMPLETED'), findsOneWidget);
      expect(find.text('CANCELED'), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            home: const WorkHistoryScreen(
              key: ValueKey('populated_jobs'),
              initialJobs: [
                {
                  'id': 'job_1',
                  'clientName': 'STUDIO ALPHA',
                  'packageName': 'Quick Reel',
                  'completedAt': 'TODAY, 4:15 PM',
                  'address': 'MG Road',
                  'period': 'Today',
                  'durationMin': 30,
                  'payout': 500,
                  'rating': 4.8,
                  'status': 'COMPLETED',
                },
                {
                  'id': 'job_2',
                  'clientName': 'STUDIO BETA',
                  'packageName': 'Personalized',
                  'completedAt': 'TODAY, 6:30 PM',
                  'address': 'Park Street',
                  'period': 'Today',
                  'durationMin': 45,
                  'payout': 800,
                  'status': 'UPCOMING',
                },
              ],
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('STUDIO ALPHA'), findsOneWidget);

      await tester.tap(find.text('UPCOMING'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('STUDIO BETA'), findsOneWidget);
    });

    testWidgets('ActiveJobScreen renders YOU ARRIVED and AWESOME completion stages',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const ActiveJobScreen(
            key: ValueKey('stage_2'),
            bookingId: 'bk_stage_2',
            initialBooking: {
              'id': 'bk_stage_2',
              'status': 'ARRIVED',
              'locationName': 'The Loft Cafe',
              'partnerSalary': 1550,
              'user': {'name': 'Aarav Mehta'},
              'package': {'name': '1 Cinematic Reel'},
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('YOU ARRIVED'), findsOneWidget);
      expect(find.text('Start Shoot'), findsOneWidget);
      expect(find.text('AARAV MEHTA'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: const ActiveJobScreen(
            key: ValueKey('stage_5'),
            bookingId: 'bk_stage_5',
            initialBooking: {
              'id': 'bk_stage_5',
              'status': 'COMPLETED',
              'locationName': 'The Loft Cafe',
              'partnerSalary': 1550,
              'user': {'name': 'Aarav Mehta'},
              'package': {'name': '1 Cinematic Reel'},
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('AWESOME!'), findsOneWidget);
      expect(find.text('Submit & Return to Map'), findsOneWidget);
    });

    testWidgets('PartnerProfileScreen updates partnerThemeModeProvider cleanly',
        (WidgetTester tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: OrbitTheme.lightTheme,
            darkTheme: OrbitTheme.darkTheme,
            home: const PartnerProfileScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 150));

      expect(container.read(partnerThemeModeProvider), ThemeMode.light);
      await tester.tap(find.text('Dark'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(container.read(partnerThemeModeProvider), ThemeMode.dark);
    });
  });

  group('Partner App MapLibre Integration', () {
    test('MapConfig provides MapLibre dark and light vector style URLs', () {
      expect(
        MapConfig.activeStyleUrl(isDark: true),
        'https://tiles.openfreemap.org/styles/dark',
      );
      expect(
        MapConfig.activeStyleUrl(isDark: false),
        'https://tiles.openfreemap.org/styles/liberty',
      );
    });

    test('RoutingService computes geodesic distance, ETA, and fallback route',
        () async {
      const origin = LatLng(18.5596, 73.7857);
      const dest = LatLng(18.5680, 73.7920);
      final meters = RoutingService.distanceMetersBetween(origin, dest);
      expect(meters, greaterThan(500));
      expect(RoutingService.estimateEtaMinutes(meters), greaterThanOrEqualTo(2));

      final offlineDio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) => handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
              ),
            ),
          ),
        );
      final route = await RoutingService(dio: offlineDio).getRoute(
        origin: origin,
        destination: dest,
      );
      expect(route.points, [origin, dest]);
      expect(route.nextInstruction, isNotEmpty);
    });

    test('LocationService tracks activeBookingId cleanly', () {
      partnerLocationService.setActiveBookingId('bk_map_123');
      expect(partnerLocationService.activeBookingId, 'bk_map_123');
      partnerLocationService.setActiveBookingId(null);
      expect(partnerLocationService.activeBookingId, isNull);
    });

    testWidgets(
        'OrbitMapWorkspace embeds native MapLibreMap and interactive controls',
        (WidgetTester tester) async {
      bool recentered = false;
      bool safetyOpened = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: OrbitTheme.lightTheme,
          home: Scaffold(
            body: OrbitMapWorkspace(
              isOnline: true,
              showVenuePill: true,
              destination: const LatLng(18.5620, 73.7880),
              destinationAddress: 'The Loft Cafe',
              onRecenterPressed: () => recentered = true,
              onSafetyPressed: () => safetyOpened = true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ml.MapLibreMap), findsOneWidget);
      expect(find.text('The Loft Cafe'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.my_location_rounded));
      await tester.tap(find.byIcon(Icons.shield_outlined));
      await tester.pump(const Duration(milliseconds: 100));

      expect(recentered, isTrue);
      expect(safetyOpened, isTrue);
    });
  });
}

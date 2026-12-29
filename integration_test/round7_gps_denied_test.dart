import 'dart:convert';
import 'dart:io';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:plan_b_trip/core/routes/app_routes.dart';
import 'package:plan_b_trip/core/state/trip_controller.dart';
import 'package:plan_b_trip/data/demo/demo_trips_data.dart';
import 'package:plan_b_trip/di/app_providers.dart';
import 'package:plan_b_trip/main.dart';
import 'package:plan_b_trip/router/app_router.dart';
import 'package:plan_b_trip/ui/sheets/event_editor_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'qa_bridge.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Round 7 v5 GPS permission denied fallback on Byc_device',
      (tester) async {
    final errors = <String>[];
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      errors.add(details.exceptionAsString());
      prevOnError?.call(details);
    };

    try {
      await QaBridge.resetConfig();
      await QaBridge.clearLogcat();

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: appServiceOverrides(prefs));
      final router = createAppRouter(initialLocation: AppRoutes.home);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          key: UniqueKey(),
          container: container,
          child: PlanBApp(router: router),
        ),
      );
      await QaBridge.settle(tester, ms: 850);

      final controller = container.read(tripControllerProvider.notifier);
      if (container.read(tripControllerProvider).archivedTrips.isEmpty) {
        await controller.initialize(
          fallbackTrip: DemoTripsData.jejuTrip(),
          fallbackArchivedTrips: DemoTripsData.defaultArchivedTrips(),
        );
        await QaBridge.settle(tester, ms: 400);
      }

      for (final el in find.byType(Scaffold).evaluate()) {
        ScaffoldMessenger.maybeOf(el)?.removeCurrentSnackBar();
      }
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byType(FloatingActionButton));
      await QaBridge.settle(tester, ms: 650);
      expect(find.byType(EventEditorSheet), findsOneWidget);

      await tester.ensureVisible(find.text('현위치로 입력'));
      await QaBridge.settle(tester, ms: 250);
      await tester.tap(find.text('현위치로 입력'));
      // Wait for Android OS runtime permission dialog, then send BACK (deny)
      await QaBridge.settle(tester, ms: 2200);
      final client = HttpClient();
      try {
        final req = await client.getUrl(
          Uri.parse('http://127.0.0.1:18923/key?code=4'),
        );
        final resp = await req.close();
        await resp.transform(utf8.decoder).join();
      } finally {
        client.close(force: true);
      }
      await QaBridge.settle(tester, ms: 1800);
      await tester.ensureVisible(find.text('현위치로 입력'));
      await QaBridge.settle(tester, ms: 400);

      // Log visible notice texts and capture state
      final bannerTexts = find
          .descendant(
            of: find.byType(EventEditorSheet),
            matching: find.byType(Text),
          )
          .evaluate()
          .map((e) => (e.widget as Text).data ?? '')
          .where((s) => s.contains('위치') || s.contains('권한') || s.contains('추천'))
          .toList();
      debugPrint('R7_DENIED_BANNER_TEXTS=$bannerTexts');
      await QaBridge.capture('03_editor_gps_permission_denied_fallback');
      expect(
        bannerTexts.any(
          (s) =>
              s.contains('위치 권한') ||
              s.contains('허용되지') ||
              s.contains('GPS 응답 시간') ||
              s.contains('추천 장소를 표시합니다'),
        ),
        isTrue,
      );
      debugPrint('R7_GPS_DENIED_FALLBACK=PASS');

      final logcat = await QaBridge.readLogcat();
      debugPrint('R7_DENIED_FLUTTER_ERRORS count=${errors.length}');
      debugPrint('R7_DENIED_LOGCAT_MATCHES count=${logcat['matchCount']}');
      expect(errors, isEmpty);
      expect(logcat['matchCount'], 0);
    } finally {
      FlutterError.onError = prevOnError;
      await QaBridge.resetConfig();
    }
  });
}

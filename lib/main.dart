// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/state/trip_controller.dart';
import 'core/theme/app_theme.dart';
import 'data/demo/demo_trips_data.dart';
import 'di/app_providers.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: appServiceOverrides(prefs),
      child: const PlanBApp(),
    ),
  );
}

/// Root application widget wiring Korean localization, Material 3 theme, and GoRouter.
class PlanBApp extends ConsumerStatefulWidget {
  const PlanBApp({
    super.key,
    this.router,
  });

  final GoRouter? router;

  @override
  ConsumerState<PlanBApp> createState() => _PlanBAppState();
}

class _PlanBAppState extends ConsumerState<PlanBApp> {
  late final GoRouter _router;
  late final bool _ownsRouter;

  @override
  void initState() {
    super.initState();
    _ownsRouter = widget.router == null;
    _router = widget.router ?? createAppRouter();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(tripControllerProvider.notifier).initialize(
            fallbackTrip: DemoTripsData.jejuTrip(),
          );
    });
  }

  @override
  void dispose() {
    if (_ownsRouter) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      tripControllerProvider.select((s) => s.themeMode),
    );
    return MaterialApp.router(
      title: 'PlanB KR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      locale: const Locale('ko', 'KR'),
      supportedLocales: const <Locale>[
        Locale('ko', 'KR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        // ignore: deprecated_member_use
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        // ignore: deprecated_member_use
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: _router,
    );
  }
}

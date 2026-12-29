// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/trip_controller.dart';
import '../../core/theme/app_colors.dart';

/// Persistent 5-tab Material 3 bottom navigation shell for PlanB KR.
///
/// Branches:
/// - 0: `일정` (Home timeline + mood tiles + CRUD FAB)
/// - 1: `플랜B` (Plan B studio assistant)
/// - 2: `예약·고정` (Import & LOCK setup; `tooltip: '가져오기'` for E2E parity)
/// - 3: `추억` (Multi-trip archive & `#tag` memory search)
/// - 4: `공유·설정` (Share, trip switcher, vehicle profile, theme & sync hub)
class PlanBShellScaffold extends ConsumerWidget {
  const PlanBShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = AppColors.of(context);
    final state = ref.watch(tripControllerProvider);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isTight = screenWidth < 390 || textScale > 1.15;

    final unconfirmedDraftCount = state.reservationDrafts
        .where((d) => !d.isDuplicate && d.selectedForLock)
        .length;

    final baseNavTheme = Theme.of(context).navigationBarTheme;
    final navTheme = isTight
        ? baseNavTheme.copyWith(
            height: 70,
            labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
              final isSelected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: screenWidth < 360 || textScale > 1.2 ? 9.5 : 10.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                letterSpacing: -0.45,
                color: isSelected ? colors.primary : colors.textMuted,
              );
            }),
            iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
              final isSelected = states.contains(WidgetState.selected);
              return IconThemeData(
                size: 21,
                color: isSelected ? colors.primary : colors.textMuted,
              );
            }),
          )
        : baseNavTheme;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.navSurface,
          border: Border(
            top: BorderSide(color: colors.border),
          ),
        ),
        child: NavigationBarTheme(
          data: navTheme,
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            destinations: <Widget>[
              const NavigationDestination(
                icon: Icon(Icons.route_outlined),
                selectedIcon: Icon(Icons.route_rounded),
                label: '일정',
                tooltip: '일정',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: state.hasPendingPatch,
                  smallSize: 8,
                  backgroundColor: colors.primary,
                  child: const Icon(Icons.auto_awesome_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: state.hasPendingPatch,
                  smallSize: 8,
                  backgroundColor: colors.primary,
                  child: const Icon(Icons.auto_awesome_rounded),
                ),
                label: '플랜B',
                tooltip: '플랜B',
              ),
              NavigationDestination(
                icon: Badge.count(
                  isLabelVisible: unconfirmedDraftCount > 0,
                  count: unconfirmedDraftCount,
                  backgroundColor: colors.lockSealFg,
                  textColor: Colors.white,
                  child: const Icon(Icons.mail_outline_rounded),
                ),
                selectedIcon: Badge.count(
                  isLabelVisible: unconfirmedDraftCount > 0,
                  count: unconfirmedDraftCount,
                  backgroundColor: colors.lockSealFg,
                  textColor: Colors.white,
                  child: const Icon(Icons.mail_rounded),
                ),
                label: '예약·고정',
                tooltip: '가져오기',
              ),
              const NavigationDestination(
                icon: Icon(Icons.auto_stories_outlined),
                selectedIcon: Icon(Icons.auto_stories_rounded),
                label: '추억',
                tooltip: '추억',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: state.pendingSyncCount > 0,
                  smallSize: 8,
                  backgroundColor: colors.offlineAccent,
                  child: const Icon(Icons.tune_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: state.pendingSyncCount > 0,
                  smallSize: 8,
                  backgroundColor: colors.offlineAccent,
                  child: const Icon(Icons.tune_rounded),
                ),
                label: '공유·설정',
                tooltip: '공유·설정',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

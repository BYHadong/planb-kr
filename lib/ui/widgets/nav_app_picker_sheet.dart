// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';

/// Bottom sheet allowing the driver to pick a Korean navigation app
/// (`카카오내비`, `티맵`, or `네이버지도`) and invoke deep-link launch.
class NavAppPickerSheet extends StatelessWidget {
  const NavAppPickerSheet({
    super.key,
    required this.destinationName,
    required this.onSelectApp,
  });

  final String destinationName;
  final ValueChanged<NavAppType> onSelectApp;

  /// Convenience helper to show this modal bottom sheet.
  static Future<NavAppType?> show(
    BuildContext context, {
    required String destinationName,
  }) {
    return showModalBottomSheet<NavAppType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusLg),
        ),
      ),
      builder: (sheetContext) => NavAppPickerSheet(
        destinationName: destinationName,
        onSelectApp: (app) => Navigator.of(sheetContext).pop(app),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.spaceLg,
          AppTokens.spaceMd,
          AppTokens.spaceLg,
          AppTokens.spaceLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTokens.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            const Text(
              '내비게이션 앱 선택',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTokens.textPrimary,
              ),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            Text(
              '목적지: $destinationName',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                color: AppTokens.textSecondary,
              ),
            ),
            const SizedBox(height: AppTokens.spaceLg),
            for (final app in NavAppType.values) ...<Widget>[
              SizedBox(
                height: AppTokens.kMinDriverTouchHeight,
                child: OutlinedButton(
                  onPressed: () => onSelectApp(app),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTokens.textPrimary,
                    side: BorderSide(color: _accentColor(app), width: 1.5),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.spaceLg,
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.navigation_rounded,
                        color: _accentColor(app),
                        size: 22,
                      ),
                      const SizedBox(width: AppTokens.spaceMd),
                      Text(
                        app.label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppTokens.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceSm),
            ],
          ],
        ),
      ),
    );
  }

  static Color _accentColor(NavAppType app) {
    return switch (app) {
      NavAppType.kakaoNavi => const Color(0xFFCA8A04),
      NavAppType.tmap => const Color(0xFF1D4ED8),
      NavAppType.naverMap => const Color(0xFF047857),
    };
  }
}

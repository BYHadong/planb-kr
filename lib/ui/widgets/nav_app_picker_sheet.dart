// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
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

  static Future<NavAppType?> show(
    BuildContext context, {
    required String destinationName,
  }) {
    final colors = AppColors.of(context);
    return showModalBottomSheet<NavAppType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.surface,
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
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: SingleChildScrollView(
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
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Text(
                '내비게이션 앱 선택',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                '목적지: $destinationName',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppTokens.spaceLg),
              for (final app in NavAppType.values) ...<Widget>[
                SizedBox(
                  height: AppTokens.kMinDriverTouchHeight,
                  child: OutlinedButton(
                    onPressed: () => onSelectApp(app),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.textPrimary,
                      side: BorderSide(
                        color: _accentColor(app, isDark: isDark),
                        width: 1.5,
                      ),
                      alignment: Alignment.centerLeft,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.spaceLg,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.navigation_rounded,
                          color: _accentColor(app, isDark: isDark),
                          size: 22,
                        ),
                        const SizedBox(width: AppTokens.spaceMd),
                        Expanded(
                          child: Text(
                            app.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colors.textMuted,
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
      ),
    );
  }

  static Color _accentColor(NavAppType app, {required bool isDark}) {
    return switch (app) {
      NavAppType.kakaoNavi =>
        isDark ? const Color(0xFFFACC15) : const Color(0xFFCA8A04),
      NavAppType.tmap =>
        isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
      NavAppType.naverMap =>
        isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
    };
  }
}

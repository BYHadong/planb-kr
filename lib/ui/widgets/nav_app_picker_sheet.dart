// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../domain/models/enums.dart';
import 'planb_icons.dart';

/// Bottom sheet allowing the driver to pick a Korean navigation app
/// (`카카오내비`, `티맵`, or `네이버지도`) with distinctive brand vector tiles.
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
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: colors.surface,
      constraints: const BoxConstraints(maxWidth: 760),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTokens.radiusXl),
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
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              Row(
                children: <Widget>[
                  const PlanBBrandMark(size: 32),
                  const SizedBox(width: AppTokens.spaceSm + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '내비게이션 앱 선택',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '목적지: $destinationName',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceLg),
              for (final app in NavAppType.values) ...<Widget>[
                Material(
                  color: isDark ? colors.surfaceMuted : colors.background,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    side: BorderSide(color: colors.border),
                  ),
                  child: InkWell(
                    onTap: () => onSelectApp(app),
                    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppTokens.kMinDriverTouchHeight + 6,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.spaceMd + 2,
                          vertical: AppTokens.spaceSm,
                        ),
                        child: Row(
                          children: <Widget>[
                            NavServiceEmblem(appType: app, size: 40),
                            const SizedBox(width: AppTokens.spaceMd),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  Text(
                                    app.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: colors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    _subtitle(app),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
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

  static String _subtitle(NavAppType app) {
    return switch (app) {
      NavAppType.kakaoNavi => '카카오맵 · 음성 길안내 연동',
      NavAppType.tmap => '실시간 교통 우회 경로',
      NavAppType.naverMap => '도보·주차장 상세 지도',
    };
  }
}

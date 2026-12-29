// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';

/// Displays online/offline state, pending offline sync count, stale snapshot
/// indicator, and an Undo action when a previous timeline snapshot exists.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({
    super.key,
    required this.isOnline,
    required this.pendingSyncCount,
    required this.canUndo,
    this.isSnapshotStale = false,
    this.onUndo,
    this.onFlushSync,
  });

  final bool isOnline;
  final int pendingSyncCount;
  final bool canUndo;
  final bool isSnapshotStale;
  final VoidCallback? onUndo;
  final VoidCallback? onFlushSync;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final showStale = isSnapshotStale || (!isOnline && pendingSyncCount > 0);
    final shouldShow = !isOnline || pendingSyncCount > 0 || canUndo || showStale;
    if (!shouldShow) {
      return const SizedBox.shrink();
    }

    final isOfflineState = !isOnline;
    final bgColor = isOfflineState ? colors.offlineBg : colors.surfaceMuted;
    final accentColor = isOfflineState ? colors.offlineAccent : colors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(
            color: isOfflineState
                ? colors.offlineAccent.withValues(alpha: 0.45)
                : colors.border,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceXs,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Wrap(
                spacing: AppTokens.spaceSm,
                runSpacing: AppTokens.spaceXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isOnline ? '온라인' : '오프라인',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: accentColor,
                        ),
                      ),
                    ],
                  ),
                  if (pendingSyncCount > 0)
                    _StatusPill(
                      label: '대기 중 $pendingSyncCount건',
                      bgColor:
                          isOfflineState ? colors.chipOverlay : colors.rainBg,
                      fgColor: isOfflineState
                          ? colors.offlineAccent
                          : colors.rainAccent,
                      onTap: isOnline ? onFlushSync : null,
                    ),
                  if (showStale)
                    _StatusPill(
                      label: '스냅샷 미최신',
                      bgColor: colors.marginTightBg,
                      fgColor: colors.marginTight,
                    ),
                ],
              ),
              if (canUndo)
                SizedBox(
                  height: 36,
                  child: Material(
                    color: colors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      side: BorderSide(
                        color: colors.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: InkWell(
                      onTap: onUndo,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.undo_rounded,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Undo',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.bgColor,
    required this.fgColor,
    this.onTap,
  });

  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppTokens.radiusXs),
        border: Border.all(color: fgColor.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fgColor,
          fontFeatures: AppTokens.tabularFigures,
        ),
      ),
    );

    if (onTap == null) return pill;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusXs),
      child: pill,
    );
  }
}

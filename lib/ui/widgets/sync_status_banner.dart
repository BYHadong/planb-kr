// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Displays online/offline state, pending offline sync count, stale snapshot
/// indicator, and an Undo button when a previous timeline snapshot exists.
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
    final showStale = isSnapshotStale || (!isOnline && pendingSyncCount > 0);
    final shouldShow = !isOnline || pendingSyncCount > 0 || canUndo || showStale;
    if (!shouldShow) {
      return const SizedBox.shrink();
    }

    final isOfflineState = !isOnline;
    final bgColor =
        isOfflineState ? AppTokens.offlineBg : AppTokens.surfaceMuted;
    final accentColor =
        isOfflineState ? AppTokens.offlineAccent : AppTokens.primary;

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
            color: isOfflineState ? AppTokens.offlineAccent : AppTokens.border,
          ),
        ),
      ),
      child: Wrap(
        spacing: AppTokens.spaceSm,
        runSpacing: AppTokens.spaceXs,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                size: 18,
                color: accentColor,
              ),
              const SizedBox(width: AppTokens.spaceXs + 2),
              Text(
                isOnline ? '온라인' : '오프라인',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
              ),
              if (pendingSyncCount > 0) ...<Widget>[
                const SizedBox(width: AppTokens.spaceSm),
                _StatusPill(
                  label: '대기 중 $pendingSyncCount건',
                  bgColor: isOfflineState
                      ? Colors.white.withValues(alpha: 0.7)
                      : AppTokens.rainBg,
                  fgColor: isOfflineState
                      ? AppTokens.offlineAccent
                      : AppTokens.rainAccent,
                  onTap: isOnline ? onFlushSync : null,
                ),
              ],
              if (showStale) ...<Widget>[
                const SizedBox(width: AppTokens.spaceSm),
                const _StatusPill(
                  label: '스냅샷 미최신',
                  bgColor: AppTokens.marginTightBg,
                  fgColor: AppTokens.marginTight,
                ),
              ],
            ],
          ),
          if (canUndo)
            SizedBox(
              height: 40,
              child: TextButton.icon(
                onPressed: onUndo,
                style: TextButton.styleFrom(
                  foregroundColor: AppTokens.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.spaceMd,
                  ),
                  minimumSize: const Size(0, 40),
                ),
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text(
                  'Undo',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
        ],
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
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(color: fgColor.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fgColor,
        ),
      ),
    );

    if (onTap == null) return pill;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      child: pill,
    );
  }
}

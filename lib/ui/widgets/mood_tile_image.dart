// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/enums.dart';
import '../../domain/models/timeline_event.dart';
import '../../domain/services/mood_tile_catalog.dart';
import 'planb_icons.dart';

/// Rounded artwork thumbnail rendering a bundled offline mood-tile PNG
/// (`assets/mood_tiles/*.png`) with crisp error fallback to vector medallion.
class MoodTileImage extends StatelessWidget {
  const MoodTileImage({
    super.key,
    required this.preset,
    this.size = 64,
    this.borderRadius,
    this.fallbackCategory = EventCategory.attraction,
    this.isLocked = false,
    this.showLockSeal = false,
    this.showRainBadge = false,
  });

  /// Convenience factory that resolves the best mood tile directly for [event].
  factory MoodTileImage.forEvent({
    Key? key,
    required TimelineEvent event,
    bool isRainyContext = false,
    double size = 64,
    double? borderRadius,
    bool showLockSeal = false,
    bool showRainBadge = false,
  }) {
    final preset = MoodTileCatalog.resolveForEvent(
      event,
      isRainyContext: isRainyContext,
    );
    return MoodTileImage(
      key: key,
      preset: preset,
      size: size,
      borderRadius: borderRadius,
      fallbackCategory: event.category,
      isLocked: event.isLocked,
      showLockSeal: showLockSeal,
      showRainBadge: showRainBadge,
    );
  }

  final MoodTilePreset preset;
  final double size;
  final double? borderRadius;
  final EventCategory fallbackCategory;
  final bool isLocked;
  final bool showLockSeal;
  final bool showRainBadge;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = borderRadius ?? (size * 0.22);
    final cachePx = (size * 2.5).round().clamp(64, 512);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
              ),
              child: Image.asset(
                preset.assetPath,
                width: size,
                height: size,
                fit: BoxFit.cover,
                cacheWidth: cachePx,
                cacheHeight: cachePx,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, _, _) => Center(
                  child: PlanBCategoryMedallion(
                    category: fallbackCategory,
                    isLocked: isLocked,
                    size: size * 0.78,
                  ),
                ),
              ),
            ),
          ),
          // Crisp delicate inner hairline ring for editorial polish
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.08),
                  width: 0.8,
                ),
              ),
            ),
          ),
          if (showLockSeal)
            Positioned(
              right: 4,
              top: 4,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: colors.lockSealBg.withValues(alpha: 0.94),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.2),
                ),
                child: Icon(
                  Icons.lock_rounded,
                  size: 10.5,
                  color: colors.lockSealFg,
                ),
              ),
            ),
          if (showRainBadge && !showLockSeal)
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: colors.rainAccent.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.water_drop_rounded,
                  size: 10,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

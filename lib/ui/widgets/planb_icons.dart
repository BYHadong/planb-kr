import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/models/enums.dart';

/// Bespoke geometric vector iconography system for PlanB KR.
///
/// Built with crisp `CustomPainter` paths, rounded caps, and theme-aware tones
/// inspired by Korean expressway signage and ccNC instrument clusters.

/// Signature PlanB KR brand emblem: cobalt squircle with white + amber-gold
/// bifurcating route-fork chevron matching the native app icon.
class PlanBBrandMark extends StatelessWidget {
  const PlanBBrandMark({
    super.key,
    this.size = 34,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.27;
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFF0A2558), Color(0xFF1252BA)],
          ),
        ),
        child: CustomPaint(
          painter: _PlanBBrandMarkPainter(),
        ),
      ),
    );
  }
}

class _PlanBBrandMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = w * 0.115;

    // Subtle highway lane horizon hairline
    final lanePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, w * 0.032)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.18, h * 0.80),
      Offset(w * 0.82, h * 0.80),
      lanePaint,
    );

    // Ghost Plan A stub (blocked straight lane)
    final ghostPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.82
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.36, h * 0.56),
      Offset(w * 0.36, h * 0.32),
      ghostPaint,
    );
    canvas.drawCircle(
      Offset(w * 0.36, h * 0.22),
      w * 0.055,
      Paint()..color = const Color(0xFF93C5FD).withValues(alpha: 0.72),
    );

    // Active Plan B white trunk & smooth sweep curve
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final trunkPath = Path()
      ..moveTo(w * 0.36, h * 0.82)
      ..lineTo(w * 0.36, h * 0.60)
      ..cubicTo(w * 0.36, h * 0.44, w * 0.46, h * 0.35, w * 0.64, h * 0.32);
    canvas.drawPath(trunkPath, whitePaint);

    // Amber-gold luminous Plan B branch accent + sharp directional chevron
    final amberPaint = Paint()
      ..color = const Color(0xFFFBBF24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final branchPath = Path()
      ..moveTo(w * 0.46, h * 0.42)
      ..cubicTo(w * 0.54, h * 0.33, w * 0.63, h * 0.31, w * 0.76, h * 0.30);
    canvas.drawPath(branchPath, amberPaint);

    final chevron = Path()
      ..moveTo(w * 0.62, h * 0.17)
      ..lineTo(w * 0.79, h * 0.295)
      ..lineTo(w * 0.63, h * 0.44);
    canvas.drawPath(chevron, amberPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Architectural squircle medallion holding a bespoke vector glyph per category.
class PlanBCategoryMedallion extends StatelessWidget {
  const PlanBCategoryMedallion({
    super.key,
    required this.category,
    this.isLocked = false,
    this.size = 40,
  });

  final EventCategory category;
  final bool isLocked;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppColors.of(context);
    final (bg, fg) = _categoryPalette(category, isDark: isDark, colors: colors);
    final radius = size * 0.28;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: fg.withValues(alpha: isDark ? 0.28 : 0.16),
          width: 1.0,
        ),
      ),
      child: Center(
        child: SizedBox(
          width: size * 0.56,
          height: size * 0.56,
          child: CustomPaint(
            painter: _CategoryGlyphPainter(category: category, color: fg),
          ),
        ),
      ),
    );
  }

  static (Color bg, Color fg) _categoryPalette(
    EventCategory category, {
    required bool isDark,
    required AppColors colors,
  }) {
    return switch (category) {
      EventCategory.carRental => isDark
          ? (const Color(0xFF2B2210), const Color(0xFFFBBF24))
          : (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
      EventCategory.accommodation => isDark
          ? (const Color(0xFF1E293B), const Color(0xFF93C5FD))
          : (const Color(0xFFE2E8F0), const Color(0xFF1E293B)),
      EventCategory.restaurant => isDark
          ? (const Color(0xFF341C13), const Color(0xFFFB923C))
          : (const Color(0xFFFFEDD5), const Color(0xFFC2410C)),
      EventCategory.cafe => isDark
          ? (const Color(0xFF2B201A), const Color(0xFFFDBA74))
          : (const Color(0xFFF5ECE3), const Color(0xFF7C4A21)),
      EventCategory.attraction => isDark
          ? (const Color(0xFF0A332A), const Color(0xFF34D399))
          : (const Color(0xFFE6F7F1), const Color(0xFF047857)),
      EventCategory.shopping => isDark
          ? (const Color(0xFF1D2242), const Color(0xFFA5B4FC))
          : (const Color(0xFFEEF2FF), const Color(0xFF4338CA)),
      EventCategory.rest => (colors.rainBg, colors.rainAccent),
    };
  }
}

class _CategoryGlyphPainter extends CustomPainter {
  _CategoryGlyphPainter({required this.category, required this.color});

  final EventCategory category;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.max(1.6, w * 0.095);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (category) {
      case EventCategory.carRental:
        // Car front + key-fob crest
        final roof = Path()
          ..moveTo(w * 0.19, h * 0.48)
          ..lineTo(w * 0.28, h * 0.22)
          ..lineTo(w * 0.72, h * 0.22)
          ..lineTo(w * 0.81, h * 0.48);
        canvas.drawPath(roof, stroke);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(w * 0.10, h * 0.46, w * 0.90, h * 0.74),
            Radius.circular(w * 0.12),
          ),
          stroke,
        );
        // Wheels
        canvas.drawLine(
          Offset(w * 0.22, h * 0.75),
          Offset(w * 0.22, h * 0.84),
          stroke..strokeWidth = s * 1.25,
        );
        canvas.drawLine(
          Offset(w * 0.78, h * 0.75),
          Offset(w * 0.78, h * 0.84),
          stroke,
        );
        // Headlights
        canvas.drawCircle(Offset(w * 0.28, h * 0.60), w * 0.055, fill);
        canvas.drawCircle(Offset(w * 0.72, h * 0.60), w * 0.055, fill);

      case EventCategory.accommodation:
        // Pitched architectural stay roof + warm window light
        final roof = Path()
          ..moveTo(w * 0.10, h * 0.48)
          ..lineTo(w * 0.50, h * 0.14)
          ..lineTo(w * 0.90, h * 0.48);
        canvas.drawPath(roof, stroke);
        final body = Path()
          ..moveTo(w * 0.20, h * 0.46)
          ..lineTo(w * 0.20, h * 0.86)
          ..lineTo(w * 0.80, h * 0.86)
          ..lineTo(w * 0.80, h * 0.46);
        canvas.drawPath(body, stroke);
        // Warm glowing window grid
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w * 0.50, h * 0.58),
              width: w * 0.24,
              height: h * 0.20,
            ),
            Radius.circular(w * 0.04),
          ),
          fill..color = color.withValues(alpha: 0.26),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(w * 0.50, h * 0.58),
              width: w * 0.24,
              height: h * 0.20,
            ),
            Radius.circular(w * 0.04),
          ),
          stroke..strokeWidth = s * 0.85,
        );

      case EventCategory.restaurant:
        // Korean ceramic bowl + chopsticks + steam wave
        final bowl = Path()
          ..moveTo(w * 0.12, h * 0.50)
          ..lineTo(w * 0.88, h * 0.50)
          ..cubicTo(w * 0.88, h * 0.78, w * 0.70, h * 0.86, w * 0.50, h * 0.86)
          ..cubicTo(w * 0.30, h * 0.86, w * 0.12, h * 0.78, w * 0.12, h * 0.50)
          ..close();
        canvas.drawPath(bowl, stroke);
        // Base ring
        canvas.drawLine(
          Offset(w * 0.34, h * 0.87),
          Offset(w * 0.66, h * 0.87),
          stroke,
        );
        // Steam curls
        final steam1 = Path()
          ..moveTo(w * 0.34, h * 0.38)
          ..cubicTo(w * 0.28, h * 0.28, w * 0.40, h * 0.23, w * 0.34, h * 0.14);
        final steam2 = Path()
          ..moveTo(w * 0.54, h * 0.38)
          ..cubicTo(w * 0.48, h * 0.28, w * 0.60, h * 0.23, w * 0.54, h * 0.14);
        canvas.drawPath(steam1, stroke..strokeWidth = s * 0.8);
        canvas.drawPath(steam2, stroke);
        // Slanted chopstick
        canvas.drawLine(
          Offset(w * 0.66, h * 0.46),
          Offset(w * 0.88, h * 0.18),
          stroke,
        );

      case EventCategory.cafe:
        // Drip cup + saucer + aroma curl
        final cup = Path()
          ..moveTo(w * 0.18, h * 0.36)
          ..lineTo(w * 0.72, h * 0.36)
          ..lineTo(w * 0.68, h * 0.66)
          ..cubicTo(w * 0.66, h * 0.76, w * 0.24, h * 0.76, w * 0.22, h * 0.66)
          ..close();
        canvas.drawPath(cup, stroke);
        final handle = Path()
          ..moveTo(w * 0.72, h * 0.44)
          ..cubicTo(w * 0.90, h * 0.44, w * 0.90, h * 0.64, w * 0.69, h * 0.64);
        canvas.drawPath(handle, stroke);
        // Saucer
        canvas.drawLine(
          Offset(w * 0.12, h * 0.84),
          Offset(w * 0.82, h * 0.84),
          stroke,
        );
        // Aroma curl
        final aroma = Path()
          ..moveTo(w * 0.45, h * 0.26)
          ..cubicTo(w * 0.38, h * 0.20, w * 0.52, h * 0.14, w * 0.45, h * 0.08);
        canvas.drawPath(aroma, stroke..strokeWidth = s * 0.8);

      case EventCategory.attraction:
        // Jeju volcanic cone (oreum) + coastal wave horizon
        final cone = Path()
          ..moveTo(w * 0.12, h * 0.66)
          ..lineTo(w * 0.38, h * 0.26)
          ..cubicTo(w * 0.46, h * 0.32, w * 0.54, h * 0.32, w * 0.62, h * 0.26)
          ..lineTo(w * 0.88, h * 0.66);
        canvas.drawPath(cone, stroke);
        // Coastal wave
        final wave = Path()
          ..moveTo(w * 0.10, h * 0.80)
          ..cubicTo(w * 0.28, h * 0.72, w * 0.38, h * 0.88, w * 0.54, h * 0.80)
          ..cubicTo(w * 0.68, h * 0.73, w * 0.78, h * 0.85, w * 0.90, h * 0.79);
        canvas.drawPath(wave, stroke..strokeWidth = s * 0.9);
        // Sun accent dot
        canvas.drawCircle(Offset(w * 0.74, h * 0.22), w * 0.075, fill);

      case EventCategory.shopping:
        // Market awning + storefront base
        final awning = Path()
          ..moveTo(w * 0.12, h * 0.40)
          ..lineTo(w * 0.22, h * 0.18)
          ..lineTo(w * 0.78, h * 0.18)
          ..lineTo(w * 0.88, h * 0.40)
          ..close();
        canvas.drawPath(awning, stroke);
        // Scallops
        final scallops = Path()
          ..moveTo(w * 0.12, h * 0.40)
          ..quadraticBezierTo(w * 0.24, h * 0.54, w * 0.37, h * 0.40)
          ..quadraticBezierTo(w * 0.50, h * 0.54, w * 0.63, h * 0.40)
          ..quadraticBezierTo(w * 0.76, h * 0.54, w * 0.88, h * 0.40);
        canvas.drawPath(scallops, stroke);
        final shopBody = Path()
          ..moveTo(w * 0.20, h * 0.52)
          ..lineTo(w * 0.20, h * 0.84)
          ..lineTo(w * 0.80, h * 0.84)
          ..lineTo(w * 0.80, h * 0.52);
        canvas.drawPath(shopBody, stroke);

      case EventCategory.rest:
        // Calm botanical shelter leaf
        final leaf = Path()
          ..moveTo(w * 0.22, h * 0.80)
          ..cubicTo(w * 0.16, h * 0.36, w * 0.44, h * 0.14, w * 0.82, h * 0.18)
          ..cubicTo(w * 0.82, h * 0.58, w * 0.58, h * 0.82, w * 0.22, h * 0.80)
          ..close();
        canvas.drawPath(leaf, stroke);
        final vein = Path()
          ..moveTo(w * 0.18, h * 0.84)
          ..cubicTo(w * 0.40, h * 0.62, w * 0.56, h * 0.46, w * 0.72, h * 0.28);
        canvas.drawPath(vein, stroke..strokeWidth = s * 0.8);
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryGlyphPainter oldDelegate) =>
      oldDelegate.category != category || oldDelegate.color != color;
}

/// Custom vector icons for trigger chips (`비 옴`, `휴무/대기`, `주차 대안`, `체력 방전`).
class PlanBTriggerGlyph extends StatelessWidget {
  const PlanBTriggerGlyph({
    super.key,
    required this.chip,
    this.size = 18,
    this.color,
  });

  final TriggerVariableChip chip;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final effectiveColor = color ?? colors.primary;

    if (chip == TriggerVariableChip.parkingAlternative) {
      // Authentic Korean blue-square [P] parking road sign
      return SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF1252BA),
            borderRadius: BorderRadius.circular(size * 0.24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.9),
              width: math.max(1.0, size * 0.065),
            ),
          ),
          child: Center(
            child: Text(
              'P',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.62,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TriggerGlyphPainter(chip: chip, color: effectiveColor),
      ),
    );
  }
}

class _TriggerGlyphPainter extends CustomPainter {
  _TriggerGlyphPainter({required this.chip, required this.color});

  final TriggerVariableChip chip;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.max(1.5, w * 0.11);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (chip) {
      case TriggerVariableChip.rain:
        // Angled raincloud + two crisp droplets
        final cloud = Path()
          ..moveTo(w * 0.26, h * 0.56)
          ..cubicTo(w * 0.10, h * 0.56, w * 0.08, h * 0.34, w * 0.26, h * 0.32)
          ..cubicTo(w * 0.30, h * 0.12, w * 0.60, h * 0.10, w * 0.66, h * 0.28)
          ..cubicTo(w * 0.86, h * 0.26, w * 0.92, h * 0.56, w * 0.72, h * 0.56)
          ..close();
        canvas.drawPath(cloud, stroke);
        canvas.drawLine(
          Offset(w * 0.36, h * 0.68),
          Offset(w * 0.28, h * 0.86),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.62, h * 0.68),
          Offset(w * 0.54, h * 0.86),
          stroke,
        );

      case TriggerVariableChip.closedOrWait:
        // Storefront wait clock
        canvas.drawCircle(Offset(w * 0.50, h * 0.52), w * 0.36, stroke);
        canvas.drawLine(
          Offset(w * 0.50, h * 0.32),
          Offset(w * 0.50, h * 0.52),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.50, h * 0.52),
          Offset(w * 0.66, h * 0.60),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.36, h * 0.08),
          Offset(w * 0.64, h * 0.08),
          stroke,
        );

      case TriggerVariableChip.lowEnergy:
        // Segmented energy gauge (low charge = 1 bar)
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(w * 0.08, h * 0.28, w * 0.80, h * 0.74),
            Radius.circular(w * 0.10),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(w * 0.88, h * 0.42),
          Offset(w * 0.88, h * 0.60),
          stroke..strokeWidth = s * 1.15,
        );
        final barPaint = Paint()
          ..color = color
          ..style = PaintingStyle.fill;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(w * 0.20, h * 0.40, w * 0.36, h * 0.62),
            Radius.circular(w * 0.04),
          ),
          barPaint,
        );

      case TriggerVariableChip.parkingAlternative:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _TriggerGlyphPainter oldDelegate) =>
      oldDelegate.chip != chip || oldDelegate.color != color;
}

/// Bespoke side-profile vehicle silhouettes for `ImportLockScreen`.
class PlanBVehicleSilhouette extends StatelessWidget {
  const PlanBVehicleSilhouette({
    super.key,
    required this.vehicleClass,
    required this.color,
    this.width = 58,
    this.height = 28,
  });

  final VehicleSizeClass vehicleClass;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _VehicleSilhouettePainter(
          vehicleClass: vehicleClass,
          color: color,
        ),
      ),
    );
  }
}

class _VehicleSilhouettePainter extends CustomPainter {
  _VehicleSilhouettePainter({required this.vehicleClass, required this.color});

  final VehicleSizeClass vehicleClass;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.max(1.5, h * 0.068);

    final bodyStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final bodyFill = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    final Path body;
    final Path glass;
    final double rearWheelX;
    final double frontWheelX;
    final double wheelR = h * 0.175;
    final double wheelY = h * 0.78;

    switch (vehicleClass) {
      case VehicleSizeClass.compact:
        // Snappy Korean city hatchback (e.g., Ray / Morning)
        rearWheelX = w * 0.28;
        frontWheelX = w * 0.72;
        body = Path()
          ..moveTo(w * 0.14, h * 0.74)
          ..lineTo(w * 0.16, h * 0.36)
          ..quadraticBezierTo(w * 0.20, h * 0.22, w * 0.36, h * 0.22)
          ..lineTo(w * 0.58, h * 0.22)
          ..lineTo(w * 0.74, h * 0.48)
          ..lineTo(w * 0.86, h * 0.54)
          ..lineTo(w * 0.86, h * 0.74)
          ..close();
        glass = Path()
          ..moveTo(w * 0.24, h * 0.46)
          ..lineTo(w * 0.26, h * 0.30)
          ..lineTo(w * 0.55, h * 0.30)
          ..lineTo(w * 0.65, h * 0.46)
          ..close();

      case VehicleSizeClass.sedan:
        // Balanced 3-box Korean sedan
        rearWheelX = w * 0.26;
        frontWheelX = w * 0.74;
        body = Path()
          ..moveTo(w * 0.08, h * 0.74)
          ..lineTo(w * 0.11, h * 0.52)
          ..lineTo(w * 0.25, h * 0.48)
          ..lineTo(w * 0.36, h * 0.26)
          ..lineTo(w * 0.60, h * 0.26)
          ..lineTo(w * 0.73, h * 0.48)
          ..lineTo(w * 0.90, h * 0.53)
          ..lineTo(w * 0.92, h * 0.74)
          ..close();
        glass = Path()
          ..moveTo(w * 0.30, h * 0.47)
          ..lineTo(w * 0.39, h * 0.33)
          ..lineTo(w * 0.58, h * 0.33)
          ..lineTo(w * 0.66, h * 0.47)
          ..close();

      case VehicleSizeClass.suvLarge:
        // Tall SUV / minivan silhouette (e.g., Palisade / Carnival)
        rearWheelX = w * 0.24;
        frontWheelX = w * 0.76;
        body = Path()
          ..moveTo(w * 0.07, h * 0.74)
          ..lineTo(w * 0.09, h * 0.30)
          ..quadraticBezierTo(w * 0.11, h * 0.16, w * 0.24, h * 0.16)
          ..lineTo(w * 0.62, h * 0.16)
          ..lineTo(w * 0.76, h * 0.42)
          ..lineTo(w * 0.92, h * 0.46)
          ..lineTo(w * 0.93, h * 0.74)
          ..close();
        glass = Path()
          ..moveTo(w * 0.17, h * 0.42)
          ..lineTo(w * 0.18, h * 0.25)
          ..lineTo(w * 0.60, h * 0.25)
          ..lineTo(w * 0.68, h * 0.42)
          ..close();
    }

    canvas.drawPath(body, bodyFill);
    canvas.drawPath(body, bodyStroke);
    canvas.drawPath(glass, bodyStroke..strokeWidth = s * 0.75);

    // Wheel wells + crisp hubs
    final wheelFill = Paint()..color = color;
    canvas.drawCircle(Offset(rearWheelX, wheelY), wheelR, wheelFill);
    canvas.drawCircle(Offset(frontWheelX, wheelY), wheelR, wheelFill);
    final hubPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(rearWheelX, wheelY), wheelR * 0.42, hubPaint);
    canvas.drawCircle(Offset(frontWheelX, wheelY), wheelR * 0.42, hubPaint);
  }

  @override
  bool shouldRepaint(covariant _VehicleSilhouettePainter oldDelegate) =>
      oldDelegate.vehicleClass != vehicleClass || oldDelegate.color != color;
}

/// Brand-inspired vector tiles for Korean navigation apps.
class NavServiceEmblem extends StatelessWidget {
  const NavServiceEmblem({
    super.key,
    required this.appType,
    this.size = 38,
  });

  final NavAppType appType;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.28;
    return switch (appType) {
      NavAppType.kakaoNavi => SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFFEE500),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: CustomPaint(painter: _KakaoDartPainter()),
          ),
        ),
      NavAppType.tmap => SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[Color(0xFF1D4ED8), Color(0xFF7C3AED)],
              ),
            ),
            child: CustomPaint(painter: _TmapRoutePainter()),
          ),
        ),
      NavAppType.naverMap => SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF03C75A),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: CustomPaint(painter: _NaverPinPainter()),
          ),
        ),
      NavAppType.googleMaps => SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(color: const Color(0xFF2563EB), width: 1.2),
            ),
            child: Icon(
              Icons.location_on_rounded,
              size: size * 0.58,
              color: const Color(0xFFEA4335),
            ),
          ),
        ),
      NavAppType.yahooCarNavi => SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Icon(
              Icons.directions_car_rounded,
              size: size * 0.56,
              color: Colors.white,
            ),
          ),
        ),
      NavAppType.appleMaps => SizedBox(
          width: size,
          height: size,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Icon(
              Icons.map_rounded,
              size: size * 0.56,
              color: Colors.white,
            ),
          ),
        ),
    };
  }
}

class _KakaoDartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final dart = Path()
      ..moveTo(w * 0.50, h * 0.18)
      ..lineTo(w * 0.78, h * 0.78)
      ..lineTo(w * 0.50, h * 0.64)
      ..lineTo(w * 0.22, h * 0.78)
      ..close();
    canvas.drawPath(dart, Paint()..color = const Color(0xFF191F28));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TmapRoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.14
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawLine(
      Offset(w * 0.24, h * 0.30),
      Offset(w * 0.76, h * 0.30),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.30),
      Offset(w * 0.50, h * 0.76),
      stroke,
    );
    // Route endpoint glow dot
    canvas.drawCircle(
      Offset(w * 0.76, h * 0.30),
      w * 0.08,
      Paint()..color = const Color(0xFF67E8F9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NaverPinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.135
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;
    final nPath = Path()
      ..moveTo(w * 0.30, h * 0.74)
      ..lineTo(w * 0.30, h * 0.26)
      ..lineTo(w * 0.70, h * 0.74)
      ..lineTo(w * 0.70, h * 0.26);
    canvas.drawPath(nPath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Geometric radar-route emblem for `PatchReviewScreen` empty/rollback state.
class PlanBRadarEmptyEmblem extends StatelessWidget {
  const PlanBRadarEmptyEmblem({
    super.key,
    this.size = 76,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarEmptyPainter(
          primary: colors.primary,
          accent: colors.marginTight,
          ringColor: colors.border,
        ),
      ),
    );
  }
}

class _RadarEmptyPainter extends CustomPainter {
  _RadarEmptyPainter({
    required this.primary,
    required this.accent,
    required this.ringColor,
  });

  final Color primary;
  final Color accent;
  final Color ringColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.45;

    canvas.drawCircle(
      center,
      r,
      Paint()..color = accent.withValues(alpha: 0.10),
    );
    final ringPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, r, ringPaint);
    canvas.drawCircle(center, r * 0.66, ringPaint);

    // Sweeping radar arc
    final arcPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.66),
      -math.pi * 0.65,
      math.pi * 0.72,
      false,
      arcPaint,
    );

    // Center route pin + safe check ring
    canvas.drawCircle(center, r * 0.28, Paint()..color = primary);
    canvas.drawCircle(
      center,
      r * 0.11,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarEmptyPainter oldDelegate) =>
      oldDelegate.primary != primary ||
      oldDelegate.accent != accent ||
      oldDelegate.ringColor != ringColor;
}

/// Crisp custom weather glyph for `WeatherBadge`.
class PlanBWeatherGlyph extends StatelessWidget {
  const PlanBWeatherGlyph({
    super.key,
    required this.isRainy,
    required this.color,
    this.size = 18,
  });

  final bool isRainy;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WeatherGlyphPainter(isRainy: isRainy, color: color),
      ),
    );
  }
}

class _WeatherGlyphPainter extends CustomPainter {
  _WeatherGlyphPainter({required this.isRainy, required this.color});

  final bool isRainy;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final s = math.max(1.5, w * 0.105);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (isRainy) {
      final cloud = Path()
        ..moveTo(w * 0.26, h * 0.56)
        ..cubicTo(w * 0.10, h * 0.56, w * 0.08, h * 0.34, w * 0.26, h * 0.32)
        ..cubicTo(w * 0.30, h * 0.12, w * 0.60, h * 0.10, w * 0.66, h * 0.28)
        ..cubicTo(w * 0.86, h * 0.26, w * 0.92, h * 0.56, w * 0.72, h * 0.56)
        ..close();
      canvas.drawPath(cloud, stroke);
      canvas.drawLine(
        Offset(w * 0.34, h * 0.68),
        Offset(w * 0.27, h * 0.86),
        stroke,
      );
      canvas.drawLine(
        Offset(w * 0.56, h * 0.68),
        Offset(w * 0.49, h * 0.86),
        stroke,
      );
      canvas.drawLine(
        Offset(w * 0.74, h * 0.68),
        Offset(w * 0.69, h * 0.82),
        stroke,
      );
    } else {
      final c = Offset(w * 0.50, h * 0.50);
      canvas.drawCircle(c, w * 0.21, stroke);
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final inner = w * 0.33;
        final outer = w * 0.44;
        canvas.drawLine(
          Offset(c.dx + math.cos(angle) * inner, c.dy + math.sin(angle) * inner),
          Offset(c.dx + math.cos(angle) * outer, c.dy + math.sin(angle) * outer),
          stroke..strokeWidth = s * 0.88,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherGlyphPainter oldDelegate) =>
      oldDelegate.isRainy != isRainy || oldDelegate.color != color;
}

/// Subtle soundwave bar glyph for the `말로 수정하기` command bar.
class PlanBVoiceWaveGlyph extends StatelessWidget {
  const PlanBVoiceWaveGlyph({
    super.key,
    required this.color,
    this.width = 20,
    this.height = 16,
  });

  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _VoiceWavePainter(color: color),
      ),
    );
  }
}

class _VoiceWavePainter extends CustomPainter {
  _VoiceWavePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, w * 0.115)
      ..strokeCap = StrokeCap.round;

    final mid = h * 0.5;
    final heights = <double>[0.28, 0.72, 0.46, 0.60, 0.24];
    for (var i = 0; i < heights.length; i++) {
      final x = w * (0.12 + i * 0.19);
      final half = h * heights[i] * 0.46;
      canvas.drawLine(Offset(x, mid - half), Offset(x, mid + half), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _VoiceWavePainter oldDelegate) =>
      oldDelegate.color != color;
}

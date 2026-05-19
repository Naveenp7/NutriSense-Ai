import 'dart:math';
import 'package:flutter/material.dart';

class GoalRing extends StatelessWidget {
  final int consumed;
  final int goal;
  final Color color;
  final double size;
  final double? strokeWidth;

  const GoalRing({
    super.key,
    required this.consumed,
    required this.goal,
    this.color = const Color(0xFFD14D72),
    this.size = 200,
    this.strokeWidth,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (consumed / (goal > 0 ? goal : 1)).clamp(0.0, 1.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return CustomPaint(
      size: Size(size, size),
      painter: GoalRingPainter(
        progress: progress,
        color: color,
        backgroundColor: isDark ? Colors.white.withOpacity(0.08) : Colors.white,
        strokeWidth: strokeWidth,
      ),
    );
  }
}

class GoalRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color backgroundColor;
  final double? strokeWidth;

  GoalRingPainter({
    required this.progress,
    required this.color,
    required this.backgroundColor,
    this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sw = strokeWidth ?? size.width * 0.12;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - sw) / 2;

    // 1. Draw Subtle Outer Shadow/Glow (The "3D" feeling)
    final shadowPaint = Paint()
      ..color = color.withAlpha(20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw * 1.4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(center, radius, shadowPaint);

    // 2. Draw Background Track (Glassy look)
    final trackPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw;
    canvas.drawCircle(center, radius, trackPaint);

    // 3. Draw Inner Shadow for intense Depth
    final innerShadowPaint = Paint()
      ..color = Colors.black.withAlpha(25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawCircle(center, radius + sw / 2, innerShadowPaint);

    // 4. Draw Progress Arc with Volumetric Gradient
    final arcPaint = Paint()
      ..shader = SweepGradient(
        colors: [color.withAlpha(100), color, color.withAlpha(200)],
        stops: const [0.0, 0.8, 1.0],
        transform: const GradientRotation(-pi / 2),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = sw;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      arcPaint,
    );

    // 5. Build the "Glowing Ember" Tip (High-End Polish)
    if (progress > 0) {
      final tipAngle = (-pi / 2) + (2 * pi * progress);
      final tipX = center.dx + radius * cos(tipAngle);
      final tipY = center.dy + radius * sin(tipAngle);
      
      final tipGlow = Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(Offset(tipX, tipY), sw / 2, tipGlow);
      
      final tipCore = Paint()..color = Colors.white.withAlpha(200);
      canvas.drawCircle(Offset(tipX, tipY), sw / 4, tipCore);
    }

    // 6. Draw Specular Polish (Premium Glass Look)
    final specPaint = Paint()
      ..color = Colors.white.withAlpha(150)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = sw * 0.15;
    
    if (progress > 0.1) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius - sw * 0.3),
        -pi / 2 + 0.2,
        (2 * pi * progress) * 0.3, // Leading highlight
        false,
        specPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

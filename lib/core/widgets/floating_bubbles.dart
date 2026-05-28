import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';

class FloatingBubbles extends StatefulWidget {
  const FloatingBubbles({super.key});

  @override
  State<FloatingBubbles> createState() => _FloatingBubblesState();
}

class _FloatingBubblesState extends State<FloatingBubbles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return CustomPaint(
              painter: _FloatingBubblesPainter(
                progress: _controller.value,
                isDark: isDark,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _FloatingBubblesPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  const _FloatingBubblesPainter({required this.progress, required this.isDark});

  static const _bubbles = [
    _BubbleSeed(x: 0.12, y: 0.16, radius: 28, speed: 0.34, phase: 0.10),
    _BubbleSeed(x: 0.84, y: 0.12, radius: 42, speed: 0.26, phase: 0.42),
    _BubbleSeed(x: 0.18, y: 0.68, radius: 48, speed: 0.22, phase: 0.76),
    _BubbleSeed(x: 0.78, y: 0.72, radius: 30, speed: 0.31, phase: 0.58),
    _BubbleSeed(x: 0.52, y: 0.38, radius: 22, speed: 0.28, phase: 0.24),
    _BubbleSeed(x: 0.92, y: 0.48, radius: 58, speed: 0.18, phase: 0.88),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final blue = AppColors.logoBlue.withValues(alpha: isDark ? 0.10 : 0.06);
    final teal =
        const Color(0xFF14B8A6).withValues(alpha: isDark ? 0.08 : 0.05);
    final fill = AppColors.logoBlue.withValues(alpha: isDark ? 0.015 : 0.02);

    for (var i = 0; i < _bubbles.length; i++) {
      final seed = _bubbles[i];
      final cycle = (progress * seed.speed + seed.phase) % 1.0;
      final drift = math.sin((progress + seed.phase) * math.pi * 2);
      final x = seed.x * size.width + drift * 14;
      final y = ((seed.y - cycle * 0.18) % 1.0) * size.height;
      final radius = seed.radius + drift * 3;

      final center = Offset(x, y);
      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i.isEven ? 1.2 : 0.8
        ..color = i.isEven ? blue : teal;

      final fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = fill;

      canvas.drawCircle(center, radius, fillPaint);
      canvas.drawCircle(center, radius, strokePaint);

      if (radius > 34) {
        canvas.drawCircle(
          center.translate(radius * 0.24, -radius * 0.24),
          radius * 0.18,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = teal,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingBubblesPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isDark != isDark;
  }
}

class _BubbleSeed {
  final double x;
  final double y;
  final double radius;
  final double speed;
  final double phase;

  const _BubbleSeed({
    required this.x,
    required this.y,
    required this.radius,
    required this.speed,
    required this.phase,
  });
}

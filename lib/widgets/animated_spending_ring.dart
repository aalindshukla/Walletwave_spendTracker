import 'dart:math';
import 'package:flutter/material.dart';

class AnimatedSpendingRing extends StatefulWidget {
  final double spent;
  final double budget;
  final double size;

  const AnimatedSpendingRing({
    super.key,
    required this.spent,
    required this.budget,
    this.size = 160,
  });

  @override
  State<AnimatedSpendingRing> createState() => _AnimatedSpendingRingState();
}

class _AnimatedSpendingRingState extends State<AnimatedSpendingRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedSpendingRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spent != widget.spent || oldWidget.budget != widget.budget) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getProgressColor(double percentage) {
    if (percentage <= 0.5) {
      return Color.lerp(
        const Color(0xFF4ECDC4),
        const Color(0xFFFFD93D),
        percentage * 2,
      )!;
    } else if (percentage <= 0.8) {
      return Color.lerp(
        const Color(0xFFFFD93D),
        const Color(0xFFFF8800),
        (percentage - 0.5) * 3.33,
      )!;
    } else {
      return Color.lerp(
        const Color(0xFFFF8800),
        const Color(0xFFFF6B6B),
        (percentage - 0.8) * 5,
      )!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final percentage = widget.budget > 0
        ? (widget.spent / widget.budget).clamp(0.0, 1.0)
        : 0.0;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final animatedPercentage = percentage * _animation.value;
        final color = _getProgressColor(animatedPercentage);

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background ring
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RingPainter(
                  progress: 1.0,
                  color: Colors.white.withOpacity(0.06),
                  strokeWidth: 10,
                ),
              ),
              // Progress ring
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _RingPainter(
                  progress: animatedPercentage,
                  color: color,
                  strokeWidth: 10,
                  hasGlow: true,
                ),
              ),
              // Center text
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(animatedPercentage * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: widget.size * 0.18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    'of budget',
                    style: TextStyle(
                      fontSize: widget.size * 0.08,
                      color: Colors.white.withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  final bool hasGlow;

  _RingPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
    this.hasGlow = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    if (hasGlow) {
      final glowPaint = Paint()
        ..color = color.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        glowPaint,
      );
    }

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}

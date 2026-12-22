import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'sales_theme.dart';

const loginBackground = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xff061d23), Color(0xff14534e), Color(0xff051a21)],
);
const loginField = Color(0xff07262e);
const loginAccent = Color(0xffa5f4b7);
const loginError = Color(0xffffb4a8);

enum PasswordMotion { typing, waiting, rejected }

class PasswordPainter extends CustomPainter {
  PasswordPainter(this.animation, this.motion, this.count)
    : super(repaint: animation);

  final Animation<double> animation;
  final PasswordMotion motion;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final failed = motion == PasswordMotion.rejected;
    final width = size.width;
    final center = width / 2;
    final depth = switch (motion) {
      PasswordMotion.typing => 5 + 13 * math.sin(t * math.pi * 2) * (1 - t),
      PasswordMotion.waiting => 5 + 18 * t,
      PasswordMotion.rejected => _stretch(t),
    };
    canvas.translate(0, size.height - 1);
    final curve = Path()
      ..moveTo(5, 0)
      ..quadraticBezierTo(center, 2 * depth, width - 5, 0);
    canvas.drawPath(curve, Paint()..color = loginField);
    canvas.drawPath(
      curve,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = failed ? loginError : loginAccent,
    );
    if (!failed || t >= 1) return;

    final pull = Curves.easeInOut.transform((t / .3).clamp(0, 1));
    final flight = ((t - .3) / .7).clamp(0.0, 1.0);
    final dots = Paint()
      ..color = salesPaper.withValues(alpha: ((1 - flight) * 4).clamp(0, 1));
    for (var i = 0; i < count; i++) {
      final offset = i - (count - 1) / 2;
      final start =
          46 + i * math.min(8.0, (width - 88).clamp(0.0, width) / count);
      final x =
          start + (center + offset * 8 - start) * pull + offset * flight * 38;
      // Launch from the taut bottom edge, then fall under constant acceleration.
      final y =
          -size.height / 2 * (1 - pull) +
          (flight == 0 ? depth : 37.0) -
          5 -
          (1020 - offset * offset * 4) * flight +
          1190 * flight * flight;
      canvas.drawCircle(Offset(x, y), 3.5, dots);
    }
  }

  double _stretch(double t) {
    if (t <= .3) return 37 * Curves.easeInOut.transform(t / .3);
    final elapsed = t - .3;
    return 37 * math.cos(elapsed * 31) * math.exp(-12 * elapsed);
  }

  @override
  bool shouldRepaint(PasswordPainter old) =>
      old.motion != motion || old.count != count || old.animation != animation;
}

/// Cover the new session while its workspace loads, without keeping the old
/// navigator or any password fields alive.
class LoginReveal extends StatelessWidget {
  const LoginReveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1250),
      child: child,
      builder: (context, progress, workspace) => AbsorbPointer(
        absorbing: progress < 1,
        child: CustomPaint(
          foregroundPainter: progress < 1 ? _SuccessPainter(progress) : null,
          child: workspace,
        ),
      ),
    );
  }
}

class _SuccessPainter extends CustomPainter {
  const _SuccessPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final bounds = Offset.zero & size;
    final opening = Curves.easeIn.transform(
      const Interval(.66, 1).transform(t),
    );
    final radius = size.bottomRight(Offset.zero).distance / 2;
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(bounds)
      ..addOval(Rect.fromCircle(center: center, radius: radius * opening));
    canvas.drawPath(
      mask,
      Paint()..shader = loginBackground.createShader(bounds),
    );
    if (opening > 0) return;
    final paint = Paint()
      ..color = loginAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final length =
        math.min(150.0, size.width * .35) *
        (1 - const Interval(0, .24).transform(t));
    final bottom = center + const Offset(0, 50);
    canvas.drawLine(
      bottom - Offset(length, 0),
      bottom + Offset(length, 0),
      paint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: 50),
      math.pi / 2,
      math.pi * 2 * const Interval(.16, .51).transform(t),
      false,
      paint,
    );
    final check = Path()
      ..moveTo(center.dx - 23, center.dy)
      ..relativeLineTo(16, 16)
      ..relativeLineTo(31, -32);
    final metric = check.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(
        0,
        metric.length * const Interval(.39, .58).transform(t),
      ),
      paint
        ..color = salesPaper
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_SuccessPainter old) => old.t != t;
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:gap/gap.dart';

import '../../../../../core/theme/app_colors.dart';

/// Splash "traço único": o símbolo é desenhado, preenche e o nome aparece.
class SplashArt extends StatelessWidget {
  const SplashArt({super.key, required this.animation});

  static const duration = Duration(milliseconds: 1750);

  final Animation<double> animation;

  double _phase(int startMs, int endMs, [Curve curve = Curves.easeOut]) {
    final total = duration.inMilliseconds;
    return Interval(startMs / total, endMs / total, curve: curve)
        .transform(animation.value);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final word = _phase(1200, 1750);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: const Size(160, 124),
              painter: SymbolPainter(
                draw: _phase(0, 800, const Cubic(.65, 0, .35, 1)),
                fill: _phase(650, 1100),
                lineFade: _phase(850, 1200),
              ),
            ),
            const Gap(28),
            // A largura fica reservada: o nome é revelado sem se mover.
            SizedBox(
              width: 190,
              child: Align(
                alignment: Alignment.centerLeft,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: word,
                    child: SvgPicture.asset(
                      'assets/images/wordmark.svg',
                      width: 190,
                      semanticsLabel: 'EuZerei',
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Opacidade do brilho de fundo.
  static double glow(double value) => const Interval(
        900 / 1750,
        1,
        curve: Curves.easeOut,
      ).transform(value);
}

class SymbolPainter extends CustomPainter {
  const SymbolPainter({
    required this.draw,
    required this.fill,
    required this.lineFade,
  });

  final double draw;
  final double fill;
  final double lineFade;

  static Path _polygon(List<double> points) {
    final path = Path()..moveTo(points[0], points[1]);
    for (var i = 2; i < points.length; i += 2) {
      path.lineTo(points[i], points[i + 1]);
    }
    return path..close();
  }

  static final _frame = _polygon(const [
    24, 60, 200.8, 60, 200.8, 88.05, 120.9, 167.95, //
    200.8, 167.95, 200.8, 196, 24, 196,
  ]);
  static final _hole = _polygon(const [
    52.05, 167.95, 81.8, 167.95, 161.7, 88.05, 52.05, 88.05, //
  ]);
  static final _arm = _polygon(const [
    52.05, 113.97, 89.45, 113.97, 89.45, 142.03, 52.05, 142.03, //
  ]);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 176.8, size.height / 136)
      ..translate(-24, -60);

    final shape = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(_frame, Offset.zero)
      ..addPath(_hole, Offset.zero)
      ..addPath(_arm, Offset.zero);
    canvas.drawPath(
      shape,
      Paint()..color = AppColors.primaryLight.withValues(alpha: fill),
    );

    if (lineFade == 1) return;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.primaryLight.withValues(alpha: 1 - lineFade);
    for (final path in [_frame, _hole, _arm]) {
      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * draw), line);
      }
    }
  }

  @override
  bool shouldRepaint(SymbolPainter old) =>
      old.draw != draw || old.fill != fill || old.lineFade != lineFade;
}

import 'dart:math' as math;
import 'package:flutter/material.dart';

class BrandLogo extends StatelessWidget {
  final double size;
  final bool showBackground;
  final bool fullBleed;

  const BrandLogo({
    super.key,
    this.size = 112,
    this.showBackground = true,
    this.fullBleed = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: BrandLogoPainter(
          showBackground: showBackground,
          fullBleed: fullBleed,
        ),
      ),
    );
  }
}

class BrandLogoPainter extends CustomPainter {
  final bool showBackground;
  final bool fullBleed;

  const BrandLogoPainter({
    this.showBackground = true,
    this.fullBleed = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;
    final rect = Offset.zero & size;

    // 1) Turkuaz Gradyan Arka Plan
    if (showBackground) {
      final bgPaint = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF0D9488), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect);

      if (fullBleed) {
        canvas.drawRect(rect, bgPaint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(26 * s)),
          bgPaint,
        );
      }
    }

    // 2) Dinamik Termal Atmosfer Yörünge Halkaları
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * s
      ..color = Colors.white.withValues(alpha: 0.16);
    canvas.drawCircle(Offset(50 * s, 50 * s), 37 * s, ringPaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6 * s
      ..color = Colors.white.withValues(alpha: 0.34);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(50 * s, 50 * s), radius: 41.5 * s),
      -math.pi * 0.78,
      math.pi * 0.62,
      false,
      arcPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(50 * s, 50 * s), radius: 41.5 * s),
      math.pi * 0.22,
      math.pi * 0.55,
      false,
      arcPaint,
    );

    // 3) Turuncu Termal Güneş / Isı Küresi (Sağ Üst)
    final sunCenter = Offset(64 * s, 33 * s);
    final haloPaint = Paint()
      ..color = const Color(0xFFF97316).withValues(alpha: 0.28);
    canvas.drawCircle(sunCenter, 16.5 * s, haloPaint);

    final sunPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFDBA74), Color(0xFFF97316), Color(0xFFEA580C)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 12 * s));
    canvas.drawCircle(sunCenter, 11.5 * s, sunPaint);

    // 4) Modern Termometre (Sol Orta)
    final whitePaint = Paint()..color = Colors.white;
    final stemRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(32.5 * s, 21 * s, 10 * s, 36 * s),
      Radius.circular(5 * s),
    );
    canvas.drawRRect(stemRect, whitePaint);
    canvas.drawCircle(Offset(37.5 * s, 58 * s), 10 * s, whitePaint);

    // Termometre içi turuncu cıva
    final mercuryPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFB923C), Color(0xFFF97316), Color(0xFFEA580C)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(34 * s, 31 * s, 7 * s, 33 * s));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(35.2 * s, 32 * s, 4.6 * s, 26 * s),
        Radius.circular(2.3 * s),
      ),
      mercuryPaint,
    );
    canvas.drawCircle(Offset(37.5 * s, 58 * s), 5.8 * s, mercuryPaint);

    // Termometre derece çizgileri
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.8 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(45 * s, 29 * s), Offset(48.5 * s, 29 * s), tickPaint);
    canvas.drawLine(Offset(45 * s, 36 * s), Offset(47.5 * s, 36 * s), tickPaint);
    canvas.drawLine(Offset(45 * s, 43 * s), Offset(48.5 * s, 43 * s), tickPaint);

    // 5) Katmanlı Giyim / Ceket İkonu (Sağ Alt)
    final jacketPath = Path()
      ..moveTo(57.5 * s, 51.5 * s)
      ..lineTo(61.5 * s, 51.5 * s)
      ..quadraticBezierTo(64.5 * s, 55.2 * s, 67.5 * s, 51.5 * s)
      ..lineTo(71.5 * s, 51.5 * s)
      ..quadraticBezierTo(75.5 * s, 52.0 * s, 77.5 * s, 56.0 * s)
      ..lineTo(80.5 * s, 65.5 * s)
      ..quadraticBezierTo(81.0 * s, 67.5 * s, 79.0 * s, 68.2 * s)
      ..lineTo(76.2 * s, 69.0 * s)
      ..quadraticBezierTo(74.8 * s, 69.3 * s, 74.2 * s, 67.8 * s)
      ..lineTo(72.5 * s, 62.5 * s)
      ..lineTo(72.5 * s, 75.5 * s)
      ..quadraticBezierTo(72.5 * s, 77.5 * s, 70.5 * s, 77.5 * s)
      ..lineTo(58.5 * s, 77.5 * s)
      ..quadraticBezierTo(56.5 * s, 77.5 * s, 56.5 * s, 75.5 * s)
      ..lineTo(56.5 * s, 62.5 * s)
      ..lineTo(54.8 * s, 67.8 * s)
      ..quadraticBezierTo(54.2 * s, 69.3 * s, 52.8 * s, 69.0 * s)
      ..lineTo(50.0 * s, 68.2 * s)
      ..quadraticBezierTo(48.0 * s, 67.5 * s, 48.5 * s, 65.5 * s)
      ..lineTo(51.5 * s, 56.0 * s)
      ..quadraticBezierTo(53.5 * s, 52.0 * s, 57.5 * s, 51.5 * s)
      ..close();

    canvas.drawPath(jacketPath, whitePaint);

    // Ceket fermuar / katman çizgisi
    final zipPaint = Paint()
      ..color = const Color(0xFF0D9488)
      ..strokeWidth = 1.7 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(64.5 * s, 56.0 * s),
      Offset(64.5 * s, 74.5 * s),
      zipPaint,
    );
  }

  @override
  bool shouldRepaint(covariant BrandLogoPainter oldDelegate) =>
      oldDelegate.showBackground != showBackground ||
      oldDelegate.fullBleed != fullBleed;
}
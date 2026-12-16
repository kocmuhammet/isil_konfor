import 'dart:math' as math;
import 'package:flutter/material.dart';

enum OutfitIconType {
  mont('mont'),
  ceket('ceket'),
  kazak('kazak'),
  tisort('tisort'),
  pantolon('pantolon'),
  sort('sort'),
  bot('bot'),
  sporAyakkabi('spor_ayakkabi'),
  atki('atki'),
  eldiven('eldiven'),
  semsiye('semsiye'),
  gozluk('gozluk'),
  gunesKremi('gunes_kremi');

  final String fileName;
  const OutfitIconType(this.fileName);
}

class OutfitIllustrationPainter extends CustomPainter {
  final OutfitIconType type;

  const OutfitIllustrationPainter(this.type);

  static const _tealDark = Color(0xFF0F766E);
  static const _teal = Color(0xFF0D9488);
  static const _tealLight = Color(0xFF14B8A6);
  static const _orange = Color(0xFFF97316);
  static const _orangeDark = Color(0xFFEA580C);
  static const _amber = Color(0xFFFBBF24);
  static const _slateDark = Color(0xFF1E293B);
  static const _slate = Color(0xFF334155);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;
    switch (type) {
      case OutfitIconType.mont:
        _paintMont(canvas, s);
      case OutfitIconType.ceket:
        _paintCeket(canvas, s);
      case OutfitIconType.kazak:
        _paintKazak(canvas, s);
      case OutfitIconType.tisort:
        _paintTisort(canvas, s);
      case OutfitIconType.pantolon:
        _paintPantolon(canvas, s);
      case OutfitIconType.sort:
        _paintSort(canvas, s);
      case OutfitIconType.bot:
        _paintBot(canvas, s);
      case OutfitIconType.sporAyakkabi:
        _paintSporAyakkabi(canvas, s);
      case OutfitIconType.atki:
        _paintAtki(canvas, s);
      case OutfitIconType.eldiven:
        _paintEldiven(canvas, s);
      case OutfitIconType.semsiye:
        _paintSemsiye(canvas, s);
      case OutfitIconType.gozluk:
        _paintGozluk(canvas, s);
      case OutfitIconType.gunesKremi:
        _paintGunesKremi(canvas, s);
    }
  }

  // 1) Kışlık Şişme Mont
  void _paintMont(Canvas canvas, double s) {
    // Kapüşon iç astarı (Turuncu)
    final hoodPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_orange, _orangeDark],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(34 * s, 10 * s, 32 * s, 18 * s));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(35 * s, 11 * s, 30 * s, 16 * s),
        Radius.circular(10 * s),
      ),
      hoodPaint,
    );

    // Gövde ve kollar (Turkuaz gradyan)
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_tealLight, _teal, _tealDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(12 * s, 20 * s, 76 * s, 68 * s));

    final jacket = Path()
      ..moveTo(35 * s, 21 * s)
      ..lineTo(65 * s, 21 * s)
      ..quadraticBezierTo(75 * s, 23 * s, 80 * s, 33 * s)
      ..lineTo(88 * s, 66 * s)
      ..quadraticBezierTo(89 * s, 70 * s, 84 * s, 71 * s)
      ..lineTo(76 * s, 72 * s)
      ..quadraticBezierTo(73 * s, 72 * s, 72 * s, 69 * s)
      ..lineTo(69 * s, 46 * s)
      ..lineTo(69 * s, 83 * s)
      ..quadraticBezierTo(69 * s, 87 * s, 64 * s, 87 * s)
      ..lineTo(36 * s, 87 * s)
      ..quadraticBezierTo(31 * s, 87 * s, 31 * s, 83 * s)
      ..lineTo(31 * s, 46 * s)
      ..lineTo(28 * s, 69 * s)
      ..quadraticBezierTo(27 * s, 72 * s, 24 * s, 72 * s)
      ..lineTo(16 * s, 71 * s)
      ..quadraticBezierTo(11 * s, 70 * s, 12 * s, 66 * s)
      ..lineTo(20 * s, 33 * s)
      ..quadraticBezierTo(25 * s, 23 * s, 35 * s, 21 * s)
      ..close();
    canvas.drawPath(jacket, bodyPaint);

    // Şişme mont dikiş çizgileri
    final quiltPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.24)
      ..strokeWidth = 2.0 * s
      ..strokeCap = StrokeCap.round;
    for (final y in [38.0, 53.0, 68.0]) {
      canvas.drawLine(Offset(32 * s, y * s), Offset(68 * s, y * s), quiltPaint);
    }

    // Orta fermuar (Turuncu)
    final zipPaint = Paint()
      ..color = _orange
      ..strokeWidth = 2.6 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(50 * s, 23 * s), Offset(50 * s, 85 * s), zipPaint);

    // Yan cepler
    final pocketPaint = Paint()
      ..color = _tealDark.withValues(alpha: 0.55)
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(36 * s, 62 * s), Offset(43 * s, 74 * s), pocketPaint);
    canvas.drawLine(Offset(64 * s, 62 * s), Offset(57 * s, 74 * s), pocketPaint);
  }

  // 2) Hafif Mevsimlik Ceket
  void _paintCeket(Canvas canvas, double s) {
    final bodyPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_slate, _slateDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(14 * s, 20 * s, 72 * s, 66 * s));

    final jacket = Path()
      ..moveTo(36 * s, 22 * s)
      ..lineTo(64 * s, 22 * s)
      ..quadraticBezierTo(74 * s, 24 * s, 79 * s, 34 * s)
      ..lineTo(86 * s, 66 * s)
      ..quadraticBezierTo(87 * s, 70 * s, 82 * s, 71 * s)
      ..lineTo(75 * s, 71 * s)
      ..lineTo(69 * s, 46 * s)
      ..lineTo(69 * s, 82 * s)
      ..quadraticBezierTo(69 * s, 85 * s, 65 * s, 85 * s)
      ..lineTo(35 * s, 85 * s)
      ..quadraticBezierTo(31 * s, 85 * s, 31 * s, 82 * s)
      ..lineTo(31 * s, 46 * s)
      ..lineTo(25 * s, 71 * s)
      ..lineTo(18 * s, 71 * s)
      ..quadraticBezierTo(13 * s, 70 * s, 14 * s, 66 * s)
      ..lineTo(21 * s, 34 * s)
      ..quadraticBezierTo(26 * s, 24 * s, 36 * s, 22 * s)
      ..close();
    canvas.drawPath(jacket, bodyPaint);

    // Turkuaz yaka ve bel lastiği
    final ribPaint = Paint()..color = _teal;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(37 * s, 18 * s, 26 * s, 7 * s),
        Radius.circular(3.5 * s),
      ),
      ribPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(31 * s, 80 * s, 38 * s, 5 * s),
        Radius.circular(2.5 * s),
      ),
      ribPaint,
    );

    // Turuncu fermuar ve göğüs rozeti
    final zipPaint = Paint()
      ..color = _orange
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(50 * s, 25 * s), Offset(50 * s, 84 * s), zipPaint);
    canvas.drawCircle(Offset(59 * s, 39 * s), 3.2 * s, Paint()..color = _orange);
  }

  // 3) Uzun Kollu Kazak
  void _paintKazak(Canvas canvas, double s) {
    final sweaterPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFB923C), _orange, _orangeDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(14 * s, 20 * s, 72 * s, 66 * s));

    final path = Path()
      ..moveTo(37 * s, 21 * s)
      ..quadraticBezierTo(50 * s, 29 * s, 63 * s, 21 * s)
      ..quadraticBezierTo(74 * s, 23 * s, 79 * s, 34 * s)
      ..lineTo(86 * s, 67 * s)
      ..quadraticBezierTo(86 * s, 71 * s, 81 * s, 71 * s)
      ..lineTo(75 * s, 71 * s)
      ..lineTo(69 * s, 46 * s)
      ..lineTo(69 * s, 82 * s)
      ..quadraticBezierTo(69 * s, 85 * s, 65 * s, 85 * s)
      ..lineTo(35 * s, 85 * s)
      ..quadraticBezierTo(31 * s, 85 * s, 31 * s, 82 * s)
      ..lineTo(31 * s, 46 * s)
      ..lineTo(25 * s, 71 * s)
      ..lineTo(19 * s, 71 * s)
      ..quadraticBezierTo(14 * s, 71 * s, 14 * s, 67 * s)
      ..lineTo(21 * s, 34 * s)
      ..quadraticBezierTo(26 * s, 23 * s, 37 * s, 21 * s)
      ..close();
    canvas.drawPath(path, sweaterPaint);

    // Turkuaz göğüs şeridi ve manşetler
    final stripePaint = Paint()..color = _teal;
    canvas.drawRect(Rect.fromLTWH(31 * s, 44 * s, 38 * s, 7 * s), stripePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(31 * s, 80 * s, 38 * s, 5 * s),
        Radius.circular(2.5 * s),
      ),
      stripePaint,
    );
  }

  // 4) Kısa Kollu Tişört
  void _paintTisort(Canvas canvas, double s) {
    final shirtPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_tealLight, _teal, _tealDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(14 * s, 20 * s, 72 * s, 66 * s));

    final path = Path()
      ..moveTo(37 * s, 21 * s)
      ..quadraticBezierTo(50 * s, 30 * s, 63 * s, 21 * s)
      ..lineTo(86 * s, 33 * s)
      ..quadraticBezierTo(89 * s, 35 * s, 87 * s, 39 * s)
      ..lineTo(79 * s, 50 * s)
      ..quadraticBezierTo(77 * s, 52 * s, 74 * s, 50 * s)
      ..lineTo(69 * s, 46 * s)
      ..lineTo(69 * s, 82 * s)
      ..quadraticBezierTo(69 * s, 85 * s, 65 * s, 85 * s)
      ..lineTo(35 * s, 85 * s)
      ..quadraticBezierTo(31 * s, 85 * s, 31 * s, 82 * s)
      ..lineTo(31 * s, 46 * s)
      ..lineTo(26 * s, 50 * s)
      ..quadraticBezierTo(23 * s, 52 * s, 21 * s, 50 * s)
      ..lineTo(13 * s, 39 * s)
      ..quadraticBezierTo(11 * s, 35 * s, 14 * s, 33 * s)
      ..close();
    canvas.drawPath(path, shirtPaint);

    // Turuncu göğüs cebi
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(54 * s, 39 * s, 9 * s, 10 * s),
        Radius.circular(2 * s),
      ),
      Paint()..color = _orange,
    );
  }

  // 5) Uzun Pantolon
  void _paintPantolon(Canvas canvas, double s) {
    final pantsPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_slate, _slateDark],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(28 * s, 14 * s, 44 * s, 74 * s));

    final pants = Path()
      ..moveTo(32 * s, 15 * s)
      ..lineTo(68 * s, 15 * s)
      ..lineTo(72 * s, 84 * s)
      ..quadraticBezierTo(72 * s, 87 * s, 68 * s, 87 * s)
      ..lineTo(56 * s, 87 * s)
      ..quadraticBezierTo(53 * s, 87 * s, 53 * s, 84 * s)
      ..lineTo(50 * s, 43 * s)
      ..lineTo(47 * s, 84 * s)
      ..quadraticBezierTo(47 * s, 87 * s, 44 * s, 87 * s)
      ..lineTo(32 * s, 87 * s)
      ..quadraticBezierTo(28 * s, 87 * s, 28 * s, 84 * s)
      ..close();
    canvas.drawPath(pants, pantsPaint);

    // Turkuaz kemer şeridi + turuncu düğme
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(31.5 * s, 15 * s, 37 * s, 6 * s),
        Radius.circular(2 * s),
      ),
      Paint()..color = _teal,
    );
    canvas.drawCircle(Offset(50 * s, 18 * s), 2.1 * s, Paint()..color = _orange);

    // Ütü çizgileri
    final creasePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.16)
      ..strokeWidth = 1.6 * s;
    canvas.drawLine(Offset(39 * s, 28 * s), Offset(38 * s, 82 * s), creasePaint);
    canvas.drawLine(Offset(61 * s, 28 * s), Offset(62 * s, 82 * s), creasePaint);
  }

  // 6) Yazlık Şort
  void _paintSort(Canvas canvas, double s) {
    final shortsPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF0EA5E9), _teal],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(24 * s, 24 * s, 52 * s, 52 * s));

    final shorts = Path()
      ..moveTo(29 * s, 25 * s)
      ..lineTo(71 * s, 25 * s)
      ..lineTo(76 * s, 69 * s)
      ..quadraticBezierTo(76 * s, 73 * s, 72 * s, 73 * s)
      ..lineTo(55 * s, 73 * s)
      ..quadraticBezierTo(52 * s, 73 * s, 52 * s, 69 * s)
      ..lineTo(50 * s, 53 * s)
      ..lineTo(48 * s, 69 * s)
      ..quadraticBezierTo(48 * s, 73 * s, 45 * s, 73 * s)
      ..lineTo(28 * s, 73 * s)
      ..quadraticBezierTo(24 * s, 73 * s, 24 * s, 69 * s)
      ..close();
    canvas.drawPath(shorts, shortsPaint);

    // Bel bandı ve turuncu bağcık
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(28.5 * s, 25 * s, 43 * s, 6.5 * s),
        Radius.circular(2.5 * s),
      ),
      Paint()..color = _tealDark,
    );
    final cordPaint = Paint()
      ..color = _orange
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(48 * s, 29 * s), Offset(45 * s, 39 * s), cordPaint);
    canvas.drawLine(Offset(52 * s, 29 * s), Offset(55 * s, 39 * s), cordPaint);
  }

  // 7) Kapalı Kışlık Bot / Ayakkabı
  void _paintBot(Canvas canvas, double s) {
    // Bot gövdesi (Turuncu-amber)
    final bootPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_orange, _orangeDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(18 * s, 22 * s, 66 * s, 56 * s));

    final boot = Path()
      ..moveTo(22 * s, 26 * s)
      ..lineTo(48 * s, 26 * s)
      ..lineTo(53 * s, 48 * s)
      ..lineTo(74 * s, 53 * s)
      ..quadraticBezierTo(84 * s, 56 * s, 84 * s, 68 * s)
      ..lineTo(84 * s, 72 * s)
      ..lineTo(20 * s, 72 * s)
      ..quadraticBezierTo(18 * s, 72 * s, 18 * s, 68 * s)
      ..close();
    canvas.drawPath(boot, bootPaint);

    // Turkuaz bilek yastığı
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(20 * s, 21 * s, 30 * s, 8 * s),
        Radius.circular(4 * s),
      ),
      Paint()..color = _teal,
    );

    // Koyu tırtıklı taban
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(17 * s, 71 * s, 68 * s, 8 * s),
        Radius.circular(4 * s),
      ),
      Paint()..color = _slateDark,
    );

    // Bağcıklar
    final lacePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(47 * s, 36 * s), Offset(54 * s, 34 * s), lacePaint);
    canvas.drawLine(Offset(49 * s, 43 * s), Offset(56 * s, 41 * s), lacePaint);
    canvas.drawLine(Offset(52 * s, 50 * s), Offset(59 * s, 48 * s), lacePaint);
  }

  // 8) Spor Ayakkabı
  void _paintSporAyakkabi(Canvas canvas, double s) {
    final upperPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_tealLight, _teal, _tealDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(14 * s, 34 * s, 72 * s, 36 * s));

    final upper = Path()
      ..moveTo(18 * s, 40 * s)
      ..quadraticBezierTo(28 * s, 47 * s, 38 * s, 38 * s)
      ..lineTo(48 * s, 38 * s)
      ..lineTo(56 * s, 48 * s)
      ..lineTo(76 * s, 52 * s)
      ..quadraticBezierTo(86 * s, 55 * s, 86 * s, 65 * s)
      ..lineTo(16 * s, 65 * s)
      ..quadraticBezierTo(14 * s, 52 * s, 18 * s, 40 * s)
      ..close();
    canvas.drawPath(upper, upperPaint);

    // Beyaz kalın taban
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(14 * s, 64 * s, 73 * s, 9 * s),
        Radius.circular(4.5 * s),
      ),
      Paint()..color = _slateDark,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(15 * s, 63 * s, 71 * s, 6 * s),
        Radius.circular(3 * s),
      ),
      Paint()..color = const Color(0xFFF1F5F9),
    );

    // Turuncu topuk hava yastığı + bağcıklar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(20 * s, 64.5 * s, 14 * s, 3.5 * s),
        Radius.circular(1.8 * s),
      ),
      Paint()..color = _orange,
    );

    final lacePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(48 * s, 42 * s), Offset(54 * s, 40 * s), lacePaint);
    canvas.drawLine(Offset(52 * s, 47 * s), Offset(58 * s, 45 * s), lacePaint);
  }

  // 9) Örgü Atkı
  void _paintAtki(Canvas canvas, double s) {
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        colors: [_orange, _orangeDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(20 * s, 18 * s, 60 * s, 68 * s));

    // Sarkıt uçlar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(31 * s, 34 * s, 14 * s, 44 * s),
        Radius.circular(5 * s),
      ),
      orangePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(53 * s, 34 * s, 14 * s, 38 * s),
        Radius.circular(5 * s),
      ),
      orangePaint,
    );

    // Turkuaz şeritler
    canvas.drawRect(Rect.fromLTWH(31 * s, 64 * s, 14 * s, 5 * s), Paint()..color = _teal);
    canvas.drawRect(Rect.fromLTWH(53 * s, 58 * s, 14 * s, 5 * s), Paint()..color = _teal);

    // Boyun halkası
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(22 * s, 18 * s, 56 * s, 21 * s),
        Radius.circular(10.5 * s),
      ),
      Paint()..color = _teal,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(24 * s, 20 * s, 52 * s, 17 * s),
        Radius.circular(8.5 * s),
      ),
      orangePaint,
    );

    // Püsküller
    final fringePaint = Paint()
      ..color = _tealDark
      ..strokeWidth = 2.0 * s
      ..strokeCap = StrokeCap.round;
    for (final x in [34.0, 38.0, 42.0]) {
      canvas.drawLine(Offset(x * s, 79 * s), Offset(x * s, 85 * s), fringePaint);
    }
    for (final x in [56.0, 60.0, 64.0]) {
      canvas.drawLine(Offset(x * s, 73 * s), Offset(x * s, 79 * s), fringePaint);
    }
  }

  // 10) Kışlık Eldiven
  void _paintEldiven(Canvas canvas, double s) {
    final glovePaint = Paint()
      ..shader = const LinearGradient(
        colors: [_tealLight, _teal, _tealDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(16 * s, 16 * s, 68 * s, 68 * s));

    // Sol eldiven
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(18 * s, 18 * s, 26 * s, 46 * s),
        Radius.circular(13 * s),
      ),
      glovePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(38 * s, 38 * s, 12 * s, 16 * s),
        Radius.circular(6 * s),
      ),
      glovePaint,
    );

    // Sağ eldiven
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(56 * s, 22 * s, 26 * s, 46 * s),
        Radius.circular(13 * s),
      ),
      glovePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(50 * s, 42 * s, 12 * s, 16 * s),
        Radius.circular(6 * s),
      ),
      glovePaint,
    );

    // Turuncu bilek manşetleri
    final cuffPaint = Paint()..color = _orange;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(17 * s, 62 * s, 28 * s, 11 * s),
        Radius.circular(5 * s),
      ),
      cuffPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(55 * s, 66 * s, 28 * s, 11 * s),
        Radius.circular(5 * s),
      ),
      cuffPaint,
    );
  }

  // 11) Yağmur Şemsiyesi
  void _paintSemsiye(Canvas canvas, double s) {
    // Sap (Koyu slate)
    final handlePaint = Paint()
      ..color = _slateDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6 * s
      ..strokeCap = StrokeCap.round;

    final handle = Path()
      ..moveTo(50 * s, 15 * s)
      ..lineTo(50 * s, 77 * s)
      ..arcTo(
        Rect.fromLTWH(38 * s, 71 * s, 12 * s, 12 * s),
        0,
        math.pi,
        false,
      );
    canvas.drawPath(handle, handlePaint);

    // Şemsiye kubbesi (Turkuaz)
    final domeRect = Rect.fromLTWH(14 * s, 20 * s, 72 * s, 64 * s);
    canvas.drawArc(
      domeRect,
      math.pi,
      math.pi,
      true,
      Paint()..color = _teal,
    );

    // Orta turuncu dilim
    canvas.drawArc(
      Rect.fromLTWH(34 * s, 20 * s, 32 * s, 64 * s),
      math.pi,
      math.pi,
      true,
      Paint()..color = _orange,
    );

    // Yağmur damlaları
    final dropPaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 2.4 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(25 * s, 12 * s), Offset(23 * s, 18 * s), dropPaint);
    canvas.drawLine(Offset(75 * s, 12 * s), Offset(73 * s, 18 * s), dropPaint);
  }

  // 12) Güneş Gözlüğü
  void _paintGozluk(Canvas canvas, double s) {
    // Çerçeve
    final framePaint = Paint()..color = _slateDark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(12 * s, 34 * s, 34 * s, 28 * s),
        Radius.circular(9 * s),
      ),
      framePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(54 * s, 34 * s, 34 * s, 28 * s),
        Radius.circular(9 * s),
      ),
      framePaint,
    );

    // Burun köprüsü ve sap menteşeleri (Turkuaz)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(43 * s, 38 * s, 14 * s, 5 * s),
        Radius.circular(2.5 * s),
      ),
      framePaint,
    );
    canvas.drawCircle(Offset(14 * s, 39 * s), 2.5 * s, Paint()..color = _teal);
    canvas.drawCircle(Offset(86 * s, 39 * s), 2.5 * s, Paint()..color = _teal);

    // Turuncu-amber camlar
    final lensPaint = Paint()
      ..shader = const LinearGradient(
        colors: [_amber, _orange, _orangeDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(15 * s, 37 * s, 70 * s, 22 * s));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(15.5 * s, 37.5 * s, 27 * s, 21 * s),
        Radius.circular(6.5 * s),
      ),
      lensPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(57.5 * s, 37.5 * s, 27 * s, 21 * s),
        Radius.circular(6.5 * s),
      ),
      lensPaint,
    );

    // Cam parlama çizgileri
    final glarePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(21 * s, 52 * s), Offset(28 * s, 42 * s), glarePaint);
    canvas.drawLine(Offset(63 * s, 52 * s), Offset(70 * s, 42 * s), glarePaint);
  }

  // 13) Güneş Kremi (SPF)
  void _paintGunesKremi(Canvas canvas, double s) {
    // Tüp gövdesi
    final tube = Path()
      ..moveTo(31 * s, 16 * s)
      ..lineTo(69 * s, 16 * s)
      ..lineTo(64 * s, 72 * s)
      ..lineTo(36 * s, 72 * s)
      ..close();
    canvas.drawPath(tube, Paint()..color = const Color(0xFFE2E8F0));

    // Üst kıvrım şeridi (Turkuaz)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(30 * s, 13 * s, 40 * s, 6 * s),
        Radius.circular(2.5 * s),
      ),
      Paint()..color = _teal,
    );

    // Alt kapak (Turkuaz)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(38 * s, 72 * s, 24 * s, 13 * s),
        Radius.circular(4 * s),
      ),
      Paint()..color = _tealDark,
    );

    // Turuncu güneş rozeti
    canvas.drawCircle(Offset(50 * s, 41 * s), 10 * s, Paint()..color = _orange);
    canvas.drawCircle(
      Offset(50 * s, 41 * s),
      13.5 * s,
      Paint()..color = _orange.withValues(alpha: 0.22),
    );

    // Etiket çizgisi
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(40 * s, 58 * s, 20 * s, 4.5 * s),
        Radius.circular(2.2 * s),
      ),
      Paint()..color = _teal,
    );
  }

  @override
  bool shouldRepaint(covariant OutfitIllustrationPainter oldDelegate) =>
      oldDelegate.type != type;
}
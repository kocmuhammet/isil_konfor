import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isil_konfor/widgets/brand_logo.dart';

Future<void> _renderIcon({
  required String path,
  required bool showBackground,
  required bool fullBleed,
  double scale = 1.0,
}) async {
  const dimension = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(
    recorder,
    const Rect.fromLTWH(0, 0, dimension, dimension),
  );

  if (scale != 1.0) {
    final offset = dimension * (1.0 - scale) / 2.0;
    canvas.translate(offset, offset);
    canvas.scale(scale);
  }

  BrandLogoPainter(
    showBackground: showBackground,
    fullBleed: fullBleed,
  ).paint(canvas, const Size(dimension, dimension));

  final picture = recorder.endRecording();
  final image = await picture.toImage(dimension.toInt(), dimension.toInt());
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

  final file = File(path);
  await file.parent.create(recursive: true);
  await file.writeAsBytes(byteData!.buffer.asUint8List());
}

void main() {
  test('Turkuaz-turuncu uygulama ve splash ikonlarini olustur', () async {
    // 1) Ana uygulama ikonu (tam turkuaz gradyan arka planli)
    await _renderIcon(
      path: 'assets/images/icon/app_icon.png',
      showBackground: true,
      fullBleed: true,
      scale: 1.0,
    );

    // 2) Android 12 splash ve adaptive foreground ikonu (seffaf ve %62 guvenli alan olcekli)
    await _renderIcon(
      path: 'assets/images/icon/splash_icon.png',
      showBackground: false,
      fullBleed: false,
      scale: 0.62,
    );
  });
}
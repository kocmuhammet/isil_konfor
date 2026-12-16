import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isil_konfor/widgets/outfit_illustrations.dart';

void main() {
  test('Tum kiyafet ve aksesuar ikonlarini PNG olarak olustur', () async {
    const dimension = 512.0;

    for (final item in OutfitIconType.values) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(
        recorder,
        const Rect.fromLTWH(0, 0, dimension, dimension),
      );

      OutfitIllustrationPainter(item)
          .paint(canvas, const Size(dimension, dimension));

      final picture = recorder.endRecording();
      final image = await picture.toImage(dimension.toInt(), dimension.toInt());
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      final file = File('assets/images/outfit/${item.fileName}.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(byteData!.buffer.asUint8List());
    }
  });
}
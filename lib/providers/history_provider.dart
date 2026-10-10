import 'package:flutter_riverpod/flutter_riverpod.dart';

// Haftalık konfor skorlarımızı tutan liste (Pazartesi'den Pazar'a)
final weeklyScoresProvider = StateProvider<List<double>>((ref) {
  return [68, 72, 75, 80, 78, 82, 71];
});

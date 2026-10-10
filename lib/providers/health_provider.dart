import 'package:flutter_riverpod/flutter_riverpod.dart';

// SADECE KALP ATIŞI BURADA OLMALI
final heartRateProvider = StateProvider<int>((ref) {
  return 72;
});

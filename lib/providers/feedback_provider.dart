import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/feedback_store.dart';
import 'settings_provider.dart';

final feedbackStoreProvider =
    Provider<FeedbackStore>((ref) => FeedbackStore(ref.watch(sharedPreferencesProvider)));

/// Yeni geri bildirim eklenince veya silinince artar.
final feedbackVersionProvider = StateProvider<int>((ref) => 0);

/// Öğrenilen kişisel ısıl eşik kaydırması (°C). 5 geri bildirime kadar 0.
final personalOffsetProvider = Provider<double>((ref) {
  ref.watch(feedbackVersionProvider);
  return ref.watch(feedbackStoreProvider).personalOffset();
});

final feedbackCountProvider = Provider<int>((ref) {
  ref.watch(feedbackVersionProvider);
  return ref.watch(feedbackStoreProvider).count;
});

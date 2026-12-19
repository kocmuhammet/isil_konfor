import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/feedback_model.dart';

/// Geri bildirimleri cihazda saklar ve KİŞİSEL ISIL EŞİĞİ öğrenir.
///
/// Her geri bildirimde kullanıcı etkin sıcaklığa (E) bir oy (v) verir.
/// Her oy basamağı ~3 °C'lik bir fark kabul edilir; kullanıcının nötr
/// hissedeceği sıcaklık Tn = E - 3·v olur. Son 40 geri bildirimin ortalaması
/// 22 °C ile karşılaştırılarak kişisel kaydırma (offset) bulunur (±6 °C ile sınırlı).
/// offset < 0: soğuğa dayanıklı, offset > 0: üşümeye yatkın.
class FeedbackStore {
  FeedbackStore(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  static const String _key = 'feedback_v1';
  static const int minForPersonalization = 5;
  static const double degreesPerVote = 3.0;

  List<ComfortFeedback> _items = [];

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _items = list
          .map((e) => ComfortFeedback.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      _items = [];
    }
  }

  Future<void> _save() async {
    await _prefs.setString(_key, jsonEncode(_items.map((e) => e.toMap()).toList()));
  }

  int get count => _items.length;
  List<ComfortFeedback> get items => List.unmodifiable(_items);
  List<ComfortFeedback> get outdoorItems => _items.where((f) => !f.indoor).toList();
  int get outdoorCount => outdoorItems.length;
  int get indoorCount => _items.length - outdoorCount;

  /// Kişiselleştirme yalnızca dış mekân oylarına dayanır.
  bool get personalized => outdoorCount >= minForPersonalization;

  Future<void> add(ComfortFeedback f) async {
    _items.add(f);
    if (_items.length > 500) _items = _items.sublist(_items.length - 500);
    await _save();
  }

  Future<void> clear() async {
    _items = [];
    await _prefs.remove(_key);
  }

  double personalOffset() {
    if (!personalized) return 0;
    final out = outdoorItems;
    final recent = out.length > 40 ? out.sublist(out.length - 40) : out;
    final mean = recent
            .map((f) => f.effTemp - degreesPerVote * f.vote)
            .reduce((a, b) => a + b) /
        recent.length;
    return (mean - 22.0).clamp(-6.0, 6.0).toDouble();
  }
}

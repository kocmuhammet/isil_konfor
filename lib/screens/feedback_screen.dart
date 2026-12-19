import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../providers/weather_provider.dart';
import '../services/feedback_service.dart';
import '../services/feedback_store.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

/// Kişisel Konfor Geri Bildirim Formu (TÜBİTAK önerisi Ek-2 + Online Ridge SGD ML).
class FeedbackScreen extends ConsumerStatefulWidget {
  final int? initialVote;
  const FeedbackScreen({super.key, this.initialVote});

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  int? _vote;
  String _activity = feedbackActivities.first;
  bool? _indoor; // null = henüz seçilmedi
  final TextEditingController _note = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _vote = widget.initialVote;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final vote = _vote;
    if (vote == null) return;
    setState(() => _sending = true);
    final ok = await submitFeedback(ref, vote: vote, activity: _activity, indoor: _indoor ?? false, note: _note.text);
    if (!mounted) return;
    setState(() => _sending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Teşekkürler! Geri bildirimin kaydedildi ve model güncellendi.'
              : 'Hava verisi alınamadı, daha sonra tekrar dene.',
        ),
      ),
    );
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final weather = ref.watch(weatherProvider).valueOrNull;
    final bio = ref.watch(biometricsProvider);
    final count = ref.watch(feedbackCountProvider);
    final offset = ref.watch(personalOffsetProvider);
    final mlModel = ref.watch(thermalMlProvider);
    // Kişiselleştirme yalnızca dış mekân oylarına dayanır.
    final outdoorCount = ref.watch(feedbackStoreProvider).outdoorCount;
    final needed = FeedbackStore.minForPersonalization - outdoorCount;

    Widget kv(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Expanded(child: Text(k, style: TextStyle(fontSize: 12.5, color: p.textSecondary))),
              Flexible(
                child: Text(
                  v,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        );

    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Konfor Geri Bildirimi',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            const InfoNote(
              icon: Icons.psychology_alt_rounded,
              text:
                  'Şu an nasıl hissettiğini bildir. Cevapların, sana özel ısıl eşiği ve '
                  'çevrimiçi makine öğrenmesi modelini eğitmek için kullanılır.',
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.sensors_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Anlık Durum',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15.5,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  kv('Zaman (otomatik)', time),
                  kv('Dış sıcaklık', weather == null ? '--' : '${weather.temperature.round()}°C'),
                  kv('Hissedilen', weather == null ? '--' : '${weather.feelsLike.round()}°C'),
                  kv('Nem', weather == null ? '--' : '%${weather.humidity}'),
                  kv('Biyometrik kaynak', bio.sourceLabel),
                  kv('Nabız${bio.simulated ? ' (sim.)' : ''}', '${bio.heartRate} bpm'),
                  kv(
                    'Vücut ısısı${bio.simulated ? ' (tahm.)' : ''}',
                    '${bio.bodyTemp.toStringAsFixed(1)} °C',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.directions_walk_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Etkinlik',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15.5,
                          color: p.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _activity,
                    isExpanded: true,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    items: [
                      for (final a in feedbackActivities) DropdownMenuItem(value: a, child: Text(a)),
                    ],
                    onChanged: (v) => setState(() => _activity = v ?? _activity),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.place_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Şu an neredesin?',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15.5,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        avatar: const Icon(Icons.park_rounded, size: 18),
                        label: const Text('Dış mekân'),
                        selected: _indoor == false,
                        onSelected: (_) => setState(() => _indoor = false),
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.home_rounded, size: 18),
                        label: const Text('İç mekân'),
                        selected: _indoor == true,
                        onSelected: (_) => setState(() => _indoor = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Kişisel eşik ve yapay zekâ modeli yalnızca dış mekân oylarıyla öğrenir.',
                    style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Şu an nasıl hissediyorsun?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: p.textPrimary),
            ),
            const SizedBox(height: 12),
            AdaptiveGrid(
              minItemWidth: 90,
              maxColumns: 5,
              spacing: 8,
              children: [
                for (final o in feedbackOptions)
                  _VoteButton(
                    emoji: o.$2,
                    label: o.$3,
                    selected: _vote == o.$1,
                    onTap: () => setState(() => _vote = o.$1),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'Ek notlar (isteğe bağlı)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: (_vote == null || _indoor == null || _sending || weather == null) ? null : _send,
              child: _sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Formu Gönder'),
            ),
            if (weather == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Hava verisi bekleniyor; veri gelince form gönderilebilir.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ),
            const SizedBox(height: 20),
            AppCard(
              color: p.primarySoft,
              borderColor: p.primary.withValues(alpha: 0.20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.auto_graph_rounded, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Kişisel Isıl Eşiğin ve ML Modeli',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    needed > 0
                        ? 'Şimdiye kadar $count geri bildirim verdin. Kişisel eşik hesabı için $needed '
                            'dış mekân oyu daha gerekli. Çevrimiçi Ridge SGD modeli (${mlModel.sampleCount} örnek) '
                            'ilk oydan itibaren öğrenmeye devam ediyor.'
                        : 'Şimdiye kadar $count geri bildirim verdin. Öğrenilen ideal sıcaklığın '
                            '≈ ${(22 + offset).toStringAsFixed(1)}°C '
                            '(genel ortalamadan ${offset >= 0 ? '+' : ''}${offset.toStringAsFixed(1)}°C). '
                            'Çevrimiçi ML modeli (${mlModel.sampleCount} örnek) ile öneriler sana göre ayarlanıyor.',
                    style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _VoteButton extends StatelessWidget {
  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _VoteButton({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: selected ? p.primarySoft : p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: selected ? p.primary : p.border, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? p.primary : p.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hızlı oy öncesi kullanıcıya iç/dış mekân sorar.
/// true = iç mekân, false = dış mekân, null = vazgeçildi.
/// İki seçenek eşit boyutta ve aynı görünümdedir; hiçbiri varsayılan olarak
/// vurgulanmaz, böylece kullanıcı bilinçli seçim yapar.
Future<bool?> askFeedbackPlace(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final p = ctx.palette;
      Widget option(IconData icon, String label, bool indoor) => Expanded(
            child: SizedBox(
              height: 96,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(ctx, indoor),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  foregroundColor: p.textPrimary,
                  side: BorderSide(color: p.border, width: 1.4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 30, color: p.primary),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
      return AlertDialog(
        title: const Text('Şu an neredesin?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yapay zekâ modeli dış hava koşullarına göre öğrenir. '
              'İç mekân oyları modeli eğitmez, yalnızca ayrıca kaydedilir.',
              style: TextStyle(fontSize: 14, height: 1.4, color: p.textSecondary),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                option(Icons.home_rounded, 'İç mekân', true),
                const SizedBox(width: 12),
                option(Icons.park_rounded, 'Dış mekân', false),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Vazgeç')),
        ],
      );
    },
  );
}

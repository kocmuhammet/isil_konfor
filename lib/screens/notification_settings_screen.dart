import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  Future<void> _syncSchedule(WidgetRef ref) async {
    await NotificationService.instance.applySchedule(
      daily: ref.read(notifDailyProvider),
      feedback: ref.read(notifFeedbackProvider),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final daily = ref.watch(notifDailyProvider);
    final extreme = ref.watch(notifExtremeProvider);
    final health = ref.watch(notifHealthProvider);
    final feedback = ref.watch(notifFeedbackProvider);

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Bildirim Ayarları',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Günlük Konfor Özeti'),
                    subtitle: const Text('Günlük hava ve giyim önerisi hatırlatmaları'),
                    value: daily,
                    onChanged: (v) async {
                      ref.read(notifDailyProvider.notifier).set(v);
                      await _syncSchedule(ref);
                    },
                  ),
                  Divider(height: 1, color: p.border),
                  SwitchListTile(
                    title: const Text('Aşırı Sıcak / Soğuk Uyarıları'),
                    subtitle: const Text('Yüksek ısıl stres durumlarında anlık uyarı'),
                    value: extreme,
                    onChanged: (v) {
                      ref.read(notifExtremeProvider.notifier).set(v);
                    },
                  ),
                  Divider(height: 1, color: p.border),
                  SwitchListTile(
                    title: const Text('Sağlık ve Aktivite Bildirimleri'),
                    subtitle: const Text('Nabız ve adım değişimlerine bağlı bilgilendirmeler'),
                    value: health,
                    onChanged: (v) {
                      ref.read(notifHealthProvider.notifier).set(v);
                    },
                  ),
                  Divider(height: 1, color: p.border),
                  SwitchListTile(
                    title: const Text('Geri Bildirim Hatırlatıcısı'),
                    subtitle: const Text('Kişisel konfor kalibrasyonu için kısa geri bildirim isteği'),
                    value: feedback,
                    onChanged: (v) async {
                      ref.read(notifFeedbackProvider.notifier).set(v);
                      await _syncSchedule(ref);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
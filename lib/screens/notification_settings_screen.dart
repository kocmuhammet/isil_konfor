import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../services/notification_service.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends ConsumerState<NotificationSettingsScreen> {
  bool? _allowed;
  bool? _exactAllowed;
  int _pendingCount = 0;
  NotificationMetrics? _metrics;

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    final ok = await NotificationService.instance.hasPermission();
    final exact = await NotificationService.instance.canScheduleExactAlarms();
    final pending = await NotificationService.instance.pendingRequests();
    final metrics = await NotificationService.instance.getMetrics();
    if (!mounted) return;
    setState(() {
      _allowed = ok;
      _exactAllowed = exact;
      _pendingCount = pending.length;
      _metrics = metrics;
    });
  }

  Future<void> _applySchedule() async {
    await NotificationService.instance.applySchedule(
      daily: ref.read(notifDailyProvider),
      feedback: ref.read(notifFeedbackProvider),
    );
    await _checkStatus();
  }

  Future<void> _grant() async {
    final ok = await NotificationService.instance.requestPermission();
    if (!mounted) return;
    setState(() => _allowed = ok);
    if (ok) {
      await _applySchedule();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('İzin verilmedi. Telefon ayarlarından bildirimleri açabilirsiniz.'),
        ),
      );
    }
  }

  Future<void> _grantExactAlarm() async {
    await NotificationService.instance.requestExactAlarmsPermission();
    await _applySchedule();
  }

  Future<void> _testInstant() async {
    final shown = await NotificationService.instance.show(
      id: 1,
      title: 'Test bildirimi',
      body: 'Anlık bildirimler çalışıyor. Dokunarak Öneriler ekranını açabilirsiniz.',
      channel: NotificationService.alertChannel,
      payload: 'recommendations',
    );
    await _checkStatus();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(shown ? 'Test bildirimi gönderildi.' : 'Önce bildirim iznini verin.'),
      ),
    );
  }

  Future<void> _testScheduled() async {
    final ok = await NotificationService.instance.scheduleTestInSeconds(10);
    await _checkStatus();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '10 saniye sonraya zamanlı test bildirimi kuruldu.'
              : 'Önce bildirim iznini verin.',
        ),
      ),
    );
  }

  Future<void> _resetMetrics() async {
    await NotificationService.instance.resetMetrics();
    await _checkStatus();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bildirim metrikleri sıfırlandı.')),
    );
  }

  String _formatIso(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')} $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = _metrics;

    Widget tile(
      String title,
      String subtitle,
      StateNotifierProvider<BoolPrefNotifier, bool> provider, {
      bool reschedule = false,
    }) {
      return SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        title: Text(title, style: TextStyle(color: p.textPrimary, fontSize: 14)),
        subtitle: Text(subtitle, style: TextStyle(color: p.textSecondary, fontSize: 12)),
        value: ref.watch(provider),
        onChanged: (v) async {
          ref.read(provider.notifier).set(v);
          if (reschedule) await _applySchedule();
        },
      );
    }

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
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            if (_allowed == false) ...[
              AppCard(
                color: Colors.orange.withOpacity(0.10),
                borderColor: Colors.orange.withOpacity(0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bildirim izni verilmemiş',
                      style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Günlük özet ve uyarıları alabilmek için bildirim izni vermeniz gerekir.',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(onPressed: _grant, child: const Text('İzin ver')),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (Platform.isAndroid && _allowed == true && _exactAllowed == false) ...[
              AppCard(
                color: Colors.amber.withOpacity(0.10),
                borderColor: Colors.amber.withOpacity(0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tam zamanlı alarm izni kapalı',
                      style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '08:00, 14:00 ve 20:00 bildirimlerinin pil tasarrufuna takılmadan tam saatinde '
                      'gelmesi için "Alarmlar ve hatırlatıcılar" iznini açmanız önerilir.',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _grantExactAlarm,
                      child: const Text('Tam zamanlı izni aç'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            InfoNote(
              icon: Icons.info_outline,
              text:
                  'Günlük özet her gün 08:00, geri bildirim hatırlatmaları 14:00 ve 20:00\'de gelir '
                  've uygulama kapalıyken de çalışır (Aktif kurulu zamanlama: $_pendingCount). '
                  'Hava ve sağlık uyarıları ise uygulama açık/arka plandayken gönderilir.',
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  tile(
                    'Günlük konfor özeti',
                    'Her sabah 08:00, giyim önerisi hatırlatması',
                    notifDailyProvider,
                    reschedule: true,
                  ),
                  Divider(height: 1, color: p.border),
                  tile(
                    'Aşırı hava uyarıları',
                    'Aşırı sıcak/soğuk, yüksek UV, kötü hava kalitesi, yağış',
                    notifExtremeProvider,
                  ),
                  Divider(height: 1, color: p.border),
                  tile(
                    'Sağlık uyarıları',
                    'Yüksek nabız gibi olağan dışı değişimler',
                    notifHealthProvider,
                  ),
                  Divider(height: 1, color: p.border),
                  tile(
                    'Konfor geri bildirimi',
                    '14:00 ve 20:00 hatırlatması: nasıl hissediyorsun?',
                    notifFeedbackProvider,
                    reschedule: true,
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Bildirim Metrikleri',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: p.textPrimary,
                        ),
                      ),
                      TextButton(
                        onPressed: _resetMetrics,
                        child: const Text('Sıfırla'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Gösterilen: ${m?.shownCount ?? 0}  •  '
                    'Zamanlanan: ${m?.scheduledCount ?? 0}  •  '
                    'Dokunulan: ${m?.tappedCount ?? 0}',
                    style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'İzin engeli: ${m?.blockedByPermissionCount ?? 0}  •  '
                    'Son gösterim: ${_formatIso(m?.lastShownAtIso)}  •  '
                    'Son dokunuş: ${_formatIso(m?.lastTappedAtIso)}',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _testInstant,
              icon: const Icon(Icons.notifications_active_outlined),
              label: const Text('Anlık test bildirimi gönder'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                side: BorderSide(color: p.primary),
                foregroundColor: p.primary,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _testScheduled,
              icon: const Icon(Icons.schedule_send_outlined),
              label: const Text('10 sn sonraya zamanlı test kur'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                side: BorderSide(color: p.border),
                foregroundColor: p.textPrimary,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
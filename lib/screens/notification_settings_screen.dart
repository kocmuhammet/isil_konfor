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
      forceReschedule: true,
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

    Widget tile({
      required IconData icon,
      required Color iconColor,
      required String title,
      required String subtitle,
      required StateNotifierProvider<BoolPrefNotifier, bool> provider,
      bool reschedule = false,
    }) {
      return SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        secondary: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        title: Text(
          title,
          style: TextStyle(color: p.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
        ),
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
                color: const Color(0xFFF97316).withValues(alpha: 0.10),
                borderColor: const Color(0xFFF97316).withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF97316).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.notifications_off_rounded,
                            color: Color(0xFFF97316),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bildirim izni verilmemiş',
                            style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Günlük özet ve uyarıları alabilmek için bildirim izni vermeniz gerekir.',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _grant,
                      icon: const Icon(Icons.notifications_active_rounded, size: 18),
                      label: const Text('İzin ver'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (Platform.isAndroid && _allowed == true && _exactAllowed == false) ...[
              AppCard(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.10),
                borderColor: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.alarm_off_rounded,
                            color: Color(0xFFF59E0B),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tam zamanlı alarm izni kapalı',
                            style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '08:00, 14:00 ve 20:00 bildirimlerinin pil tasarrufuna takılmadan tam saatinde '
                      'gelmesi için "Alarmlar ve hatırlatıcılar" iznini açmanız önerilir.',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _grantExactAlarm,
                      icon: const Icon(Icons.alarm_on_rounded, size: 18),
                      label: const Text('Tam zamanlı izni aç'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            InfoNote(
              icon: Icons.info_outline_rounded,
              text:
                  'Günlük özet her gün 08:00, geri bildirim hatırlatmaları 14:00 ve 20:00\'de gelir '
                  've uygulama kapalıyken de çalışır (Aktif kurulu zamanlama: $_pendingCount). '
                  'Hava ve sağlık uyarıları ise uygulama açık/arka plandayken gönderilir.',
            ),
            const SizedBox(height: 16),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  tile(
                    icon: Icons.wb_sunny_rounded,
                    iconColor: const Color(0xFFF59E0B),
                    title: 'Günlük konfor özeti',
                    subtitle: 'Her sabah 08:00, giyim önerisi hatırlatması',
                    provider: notifDailyProvider,
                    reschedule: true,
                  ),
                  Divider(height: 1, indent: 16, endIndent: 16, color: p.border),
                  tile(
                    icon: Icons.thunderstorm_rounded,
                    iconColor: const Color(0xFF0284C7),
                    title: 'Aşırı hava uyarıları',
                    subtitle: 'Aşırı sıcak/soğuk, yüksek UV, kötü hava kalitesi, yağış',
                    provider: notifExtremeProvider,
                  ),
                  Divider(height: 1, indent: 16, endIndent: 16, color: p.border),
                  tile(
                    icon: Icons.favorite_rounded,
                    iconColor: const Color(0xFFEF4444),
                    title: 'Sağlık uyarıları',
                    subtitle: 'Yüksek nabız gibi olağan dışı değişimler',
                    provider: notifHealthProvider,
                  ),
                  Divider(height: 1, indent: 16, endIndent: 16, color: p.border),
                  tile(
                    icon: Icons.thermostat_auto_rounded,
                    iconColor: p.primary,
                    title: 'Konfor geri bildirimi',
                    subtitle: '14:00 ve 20:00 hatırlatması: nasıl hissediyorsun?',
                    provider: notifFeedbackProvider,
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
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.primarySoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.analytics_outlined, color: p.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Bildirim Metrikleri',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _resetMetrics,
                        child: const Text('Sıfırla'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _MetricPill(label: 'Gösterilen', value: '${m?.shownCount ?? 0}', p: p),
                      const SizedBox(width: 8),
                      _MetricPill(label: 'Zamanlanan', value: '${m?.scheduledCount ?? 0}', p: p),
                      const SizedBox(width: 8),
                      _MetricPill(label: 'Dokunulan', value: '${m?.tappedCount ?? 0}', p: p),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'İzin engeli: ${m?.blockedByPermissionCount ?? 0}  •  '
                    'Son gösterim: ${_formatIso(m?.lastShownAtIso)}  •  '
                    'Son dokunuş: ${_formatIso(m?.lastTappedAtIso)}',
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _testInstant,
              icon: const Icon(Icons.notifications_active_rounded),
              label: const Text('Anlık test bildirimi gönder'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                side: BorderSide(color: p.primary),
                foregroundColor: p.primary,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _testScheduled,
              icon: const Icon(Icons.schedule_send_rounded),
              label: const Text('10 sn sonraya zamanlı test kur'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;
  final AppPalette p;

  const _MetricPill({
    required this.label,
    required this.value,
    required this.p,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
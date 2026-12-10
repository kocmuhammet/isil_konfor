import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../providers/feedback_provider.dart';
import '../providers/health_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../providers/thermal_ml_provider.dart';
import '../utils/app_info.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

/// Uygulama Ayarları: tema, örnek veri, Health Connect, ML modeli, izinler, uygulama bilgisi.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final mode = ref.watch(themeModeProvider);
    final demo = ref.watch(demoDataProvider);
    final bio = ref.watch(biometricsProvider);
    final offset = ref.watch(personalOffsetProvider);
    final mlModel = ref.watch(thermalMlProvider);

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Uygulama Ayarları',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            _title(p, 'Görünüm'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Tema', style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary)),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: ThemeMode.light, label: Text('Açık')),
                        ButtonSegment(value: ThemeMode.dark, label: Text('Koyu')),
                        ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
                      ],
                      selected: {mode},
                      onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).setMode(s.first),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sistem seçilirse uygulama telefonun karanlık mod ayarını izler.',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _title(p, 'Veri ve Kişiselleştirme'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    title: Text('Örnek veriyle doldur', style: TextStyle(color: p.textPrimary)),
                    subtitle: Text(
                      'Kaydı olmayan geçmiş saat ve günler örnek (simülasyon) veriyle gösterilir. '
                      'Kapatırsanız yalnızca gerçek kayıtlar görünür.',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    value: demo,
                    onChanged: (v) => ref.read(demoDataProvider.notifier).set(v),
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Icon(Icons.watch_outlined, color: p.primary),
                    title: Text('Health Connect & Adım Sayar Eşitle', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      bio.simulated
                          ? 'Redmi Watch 5 Lite / Health Connect izni ver veya sensörü tazele'
                          : 'Aktif kaynak: ${bio.sourceLabel}',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    onTap: () async {
                      await ref.read(biometricsProvider.notifier).connectWatch();
                      await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Sağlık ve adım kaynakları yenilendi.')),
                      );
                    },
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Icon(Icons.psychology_outlined, color: p.primary),
                    title: Text('Çevrimiçi ML & Kişisel Eşik', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      'Eşik kayması: ${offset >= 0 ? '+' : ''}${offset.toStringAsFixed(1)}°C · '
                      'Ridge SGD örneği: ${mlModel.sampleCount}',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                    trailing: TextButton(
                      onPressed: mlModel.sampleCount == 0
                          ? null
                          : () async {
                              await ref.read(thermalMlProvider.notifier).resetModel();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Çevrimiçi ML modeli ağırlıkları sıfırlandı.')),
                              );
                            },
                      child: const Text('ML Sıfırla'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _title(p, 'İzinler'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _PermissionTile(
                    icon: Icons.location_on_outlined,
                    title: 'Konum',
                    permission: Permission.locationWhenInUse,
                  ),
                  Divider(height: 1, color: p.border),
                  _PermissionTile(
                    icon: Icons.directions_walk,
                    title: 'Fiziksel aktivite (adım sayar)',
                    permission: Platform.isIOS ? Permission.sensors : Permission.activityRecognition,
                  ),
                  Divider(height: 1, color: p.border),
                  _PermissionTile(
                    icon: Icons.notifications_none,
                    title: 'Bildirimler',
                    permission: Permission.notification,
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Icon(Icons.bug_report_outlined, color: p.primary),
                    title: Text('Adım sayar tanılama', style: TextStyle(color: p.textPrimary, fontSize: 14)),
                    subtitle: Text(
                      'Adımlar gelmiyorsa sensör durumunu gösterir',
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                    trailing: Icon(Icons.chevron_right, color: p.textSecondary),
                    onTap: () => _showStepsDiagnostics(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _title(p, 'Uygulama'),
            AppCard(
              child: Column(
                children: [
                  _kv(p, 'Sürüm', AppInfo.version),
                  Divider(height: 20, color: p.border),
                  _kv(p, 'Hava verisi', 'Open-Meteo'),
                  Divider(height: 20, color: p.border),
                  _kv(p, 'Biyometrik kaynak', bio.sourceLabel),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _showStepsDiagnostics(BuildContext context, WidgetRef ref) async {
    final permission = Platform.isIOS ? Permission.sensors : Permission.activityRecognition;
    final status = await permission.status;
    if (!context.mounted) return;
    final s = ref.read(stepsProvider);

    String ago(DateTime? t) {
      if (t == null) return 'hiç olay gelmedi';
      final sec = DateTime.now().difference(t).inSeconds;
      return sec < 60 ? '$sec sn önce' : '${(sec / 60).floor()} dk önce';
    }

    final lines = <String>[
      'İzin: ${status.name}',
      'Durum: ${s.status.name}',
      'Sensör olay sayısı: ${s.eventCount}',
      'Son olay: ${ago(s.lastEvent)}',
      'Ham sayaç: ${s.rawCounter ?? '-'}',
      'Bugünkü adım: ${s.steps}',
      if (s.error != null) 'Hata: ${s.error}',
    ];

    final hint = !status.isGranted
        ? 'Fiziksel aktivite izni verilmemiş. "Yeniden başlat"a basıp izni verin ya da Ayarlar\'dan açın.'
        : (s.eventCount == 0
            ? 'İzin tamam ama sensörden olay gelmedi. Telefonu elinizde birkaç adım yürütüp tekrar bakın; '
                'gelmiyorsa bu telefonda adım sensörü olmayabilir veya pil tasarrufu uygulamayı kısıtlıyor olabilir.'
            : 'Sensör çalışıyor. Sayım, ilk olaydan sonra atılan adımlardan başlar.');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adım sayar tanılama'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final l in lines) Text(l, style: const TextStyle(fontSize: 13, height: 1.6)),
              const SizedBox(height: 12),
              Text(hint, style: const TextStyle(fontSize: 12.5, height: 1.4)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(stepsProvider.notifier).requestAgain();
            },
            child: const Text('Yeniden başlat'),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Kapat')),
        ],
      ),
    );
  }

  Widget _title(AppPalette p, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 4),
        child: Text(
          text,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: p.textSecondary),
        ),
      );

  Widget _kv(AppPalette p, String k, String v) => Row(
        children: [
          Expanded(child: Text(k, style: TextStyle(color: p.textPrimary))),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: TextStyle(color: p.textSecondary),
            ),
          ),
        ],
      );
}

class _PermissionTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final Permission permission;

  const _PermissionTile({required this.icon, required this.title, required this.permission});

  @override
  State<_PermissionTile> createState() => _PermissionTileState();
}

class _PermissionTileState extends State<_PermissionTile> {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FutureBuilder<PermissionStatus>(
      future: widget.permission.status,
      builder: (context, snap) {
        final granted = snap.data?.isGranted ?? false;
        final text = !snap.hasData
            ? 'Kontrol ediliyor...'
            : (granted ? 'Verildi' : 'Verilmedi - ayarlardan açabilirsiniz');
        return ListTile(
          leading: Icon(widget.icon, color: p.primary),
          title: Text(widget.title, style: TextStyle(color: p.textPrimary, fontSize: 14)),
          subtitle: Text(
            text,
            style: TextStyle(color: granted ? p.primary : p.textSecondary, fontSize: 12),
          ),
          trailing: Icon(Icons.chevron_right, color: p.textSecondary),
          onTap: () async {
            await openAppSettings();
            if (mounted) setState(() {});
          },
        );
      },
    );
  }
}

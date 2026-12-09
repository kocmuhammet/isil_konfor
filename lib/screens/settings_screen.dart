// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/health_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final themeMode = ref.watch(themeModeProvider);
    final demo = ref.watch(demoDataProvider);
    final offset = ref.watch(personalOffsetProvider);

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
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 16),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.brightness_6_outlined, color: p.primary),
                    title: const Text('Görünüm / Tema'),
                    subtitle: Text(
                      themeMode == ThemeMode.dark
                          ? 'Koyu Tema'
                          : themeMode == ThemeMode.light
                              ? 'Açık Tema'
                              : 'Sistem Varsayılanı',
                    ),
                    onTap: () => ref.read(themeModeProvider.notifier).cycle(),
                  ),
                  Divider(height: 1, color: p.border),
                  SwitchListTile(
                    title: const Text('Örnek Geçmiş Verisi'),
                    subtitle: const Text('Kayıt bulunmayan gün/saatleri örnek verilerle doldur'),
                    value: demo,
                    onChanged: (v) => ref.read(demoDataProvider.notifier).set(v),
                  ),
                  Divider(height: 1, color: p.border),
                  ListTile(
                    leading: Icon(Icons.watch_outlined, color: p.primary),
                    title: const Text('Health Connect & Adım Sayar Eşitle'),
                    subtitle: const Text('Redmi Watch 5 Lite ve telefon sensörünü tazele'),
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
                    leading: Icon(Icons.thermostat_outlined, color: p.primary),
                    title: const Text('Kişisel Konfor Ofseti'),
                    subtitle: Text('${offset >= 0 ? '+' : ''}${offset.toStringAsFixed(2)} PMV'),
                    trailing: TextButton(
                      onPressed: () => ref.read(personalOffsetProvider.notifier).set(0.0),
                      child: const Text('Sıfırla'),
                    ),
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
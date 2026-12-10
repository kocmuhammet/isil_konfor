import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'providers/settings_provider.dart';
import 'screens/main_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'utils/app_navigator.dart';
import 'utils/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final prefs = await SharedPreferences.getInstance();
  await NotificationService.instance.init();
  // İzin varsa uygulama açılışında günlük (08:00) ve geri bildirim (14:00, 20:00)
  // bildirimlerini tazele.
  await NotificationService.instance.applySchedule(
    daily: prefs.getBool('notif_daily') ?? true,
    feedback: prefs.getBool('notif_feedback') ?? true,
  );

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const IsilKonforApp(),
    ),
  );
}

class IsilKonforApp extends ConsumerWidget {
  const IsilKonforApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Isıl Konfor',
      navigatorKey: appNavigatorKey,
      // Tarih seçici, kopyala/yapıştır menüsü vb. sistem metinleri Türkçe olsun
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      // Tüm telefonlarda taşmayı önlemek için:
      // 1) sistem yazı boyutu en fazla %120 büyütülür,
      // 2) tablet/katlanabilir gibi geniş ekranlarda içerik 600 dp ile sınırlanır.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
          ),
          child: ColoredBox(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        );
      },
      home: authState.when(
        data: (user) => user != null ? const MainScreen() : const WelcomeScreen(),
        loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (error, stackTrace) => const WelcomeScreen(),
      ),
    );
  }
}

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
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
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Açılışta bir servis hata verirse ya da takılırsa uygulama açılış ekranında
  // sonsuza kadar beklemesin: her adım korumalı, runApp her durumda çağrılır.
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 10));
  } catch (e, st) {
    debugPrint('Firebase başlatılamadı: $e\n$st');
  }

  final prefs = await SharedPreferences.getInstance();

  try {
    await NotificationService.instance.init().timeout(const Duration(seconds: 5));
  } catch (e, st) {
    // Bildirimler çalışmasa da uygulama açılmalı.
    debugPrint('Bildirim servisi başlatılamadı: $e\n$st');
  }

  // Emniyet: açılış ekranı en geç 6 sn sonra kaldırılır.
  Future.delayed(const Duration(seconds: 6), FlutterNativeSplash.remove);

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

    if (!authState.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        FlutterNativeSplash.remove();
      });
    }

    return MaterialApp(
      title: 'Isıl Konfor',
      navigatorKey: appNavigatorKey,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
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
        loading: () => const Scaffold(body: SizedBox.shrink()),
        error: (error, stackTrace) => const WelcomeScreen(),
      ),
    );
  }
}
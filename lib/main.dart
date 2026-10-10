import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'utils/constants.dart';
import 'screens/welcome_screen.dart';
import 'screens/main_screen.dart';
import 'services/auth_service.dart'; // Auth Provider'ı dinlemek için ekledik

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const ProviderScope(child: IsilKonforApp()));
}

// Artık Riverpod'u dinleyeceğimiz için ConsumerWidget kullanıyoruz
class IsilKonforApp extends ConsumerWidget {
  const IsilKonforApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kullanıcının anlık giriş durumunu dinliyoruz
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      title: 'Isıl Konfor',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.backgroundWhite,
        primaryColor: AppColors.primaryGreen,
        textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      // home parametresini authState'e göre dinamik hale getirdik:
      home: authState.when(
        data: (user) {
          // Eğer user null değilse (giriş yapılmışsa) direkt Ana Sayfaya at
          if (user != null) {
            return const MainScreen();
          }
          // Eğer giriş yapılmamışsa Karşılama (Giriş) ekranını göster
          return const WelcomeScreen();
        },
        // Durum kontrol edilirken ekranda kısa süreli bir yükleniyor ikonu çıkar
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator(color: AppColors.primaryGreen)),
        ),
        // Beklenmeyen bir hata olursa güvenlik amaçlı WelcomeScreen'e at
        error: (error, stackTrace) => const WelcomeScreen(),
      ),
    );
  }
}
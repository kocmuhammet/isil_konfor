import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/brand_logo.dart';
import 'login_screen.dart';
import 'main_screen.dart';
import 'phone_login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _googleLoading = false;

  Future<void> _google() async {
    setState(() => _googleLoading = true);
    final result = await ref.read(authServiceProvider).signInWithGoogle();
    if (!mounted) return;
    setState(() => _googleLoading = false);

    if (result == 'Başarılı') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
      );
    } else if (result != 'İptal edildi') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AuthScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandLogo(size: 112)),
          const SizedBox(height: 28),
          Text.rich(
            TextSpan(
              style: TextStyle(fontSize: 30, color: p.primary, fontWeight: FontWeight.bold),
              children: const [
                TextSpan(text: 'Isıl Konfor\n'),
                TextSpan(text: 've Giyim Rehberi', style: TextStyle(fontWeight: FontWeight.w500)),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          Text(
            'Çevresel koşullar ve vücut verilerinize göre size en uygun giyim önerilerini sunuyoruz.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: p.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 36),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: p.primary,
              foregroundColor: isDark ? Colors.black87 : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: const Text(
              'Giriş Yap',
              style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: p.primary, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(
              'Kayıt Ol',
              style: TextStyle(fontSize: 16.5, color: p.primary, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 24),
          const OrDivider(),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _googleLoading ? null : _google,
            icon: _googleLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.g_mobiledata_rounded, size: 32, color: Colors.red),
            label: Text(
              'Google ile Devam Et',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: p.textPrimary),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              backgroundColor: p.card,
              side: BorderSide(color: p.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
            ),
            icon: Icon(Icons.phone_android_rounded, color: p.primary),
            label: Text(
              'Telefon ile Devam Et',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: p.textPrimary),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: p.card,
              side: BorderSide(color: p.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 16),
          const KvkkNotice(),
        ],
      ),
    );
  }
}
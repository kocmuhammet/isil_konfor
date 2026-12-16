import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/app_theme.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/brand_logo.dart';
import 'kvkk_screen.dart';
import 'login_screen.dart';
import 'main_screen.dart';
import 'phone_login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _kvkkAccepted = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _snack(String text, {Color color = Colors.red}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: color),
    );
  }

  Future<void> _register() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      _snack('E-posta ve şifrenizi girin.', color: Colors.orange);
      return;
    }
    if (password.length < 6) {
      _snack('Şifre en az 6 karakter olmalı.', color: Colors.orange);
      return;
    }
    if (!_kvkkAccepted) {
      _snack('Devam etmek için Aydınlatma Metni\'ni okuduğunuzu onaylayın.', color: Colors.orange);
      return;
    }

    setState(() => _isLoading = true);
    final result = await ref.read(authServiceProvider).signUp(email: email, password: password);

    if (result == 'Başarılı') {
      final name = _nameController.text.trim();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (name.isNotEmpty && uid != null) {
        try {
          await ref.read(firestoreServiceProvider).updateFields(uid, {'name': name});
        } catch (_) {}
      }
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result == 'Başarılı') {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
        (route) => false,
      );
    } else {
      _snack(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AuthScaffold(
      title: 'Kayıt Ol',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandLogo(size: 96)),
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: 'Ad Soyad (isteğe bağlı)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: 'E-Posta',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 16),
          PasswordField(
            controller: _passwordController,
            label: 'Şifre (en az 6 karakter)',
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _kvkkAccepted,
            onChanged: (v) => setState(() => _kvkkAccepted = v ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: Text(
              'Kişisel verilerimin işlenmesine ilişkin Aydınlatma Metni\'ni okudum ve anladım.',
              style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.35),
            ),
            subtitle: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const KvkkScreen()),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Aydınlatma Metnini oku',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: p.primary,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: (_isLoading || !_kvkkAccepted) ? null : _register,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(
                    'Kayıt İşlemini Tamamla',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
          ),
          const SizedBox(height: 20),
          const OrDivider(),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
            ),
            icon: Icon(Icons.phone_android_rounded, color: p.primary),
            label: Text(
              'Telefonla Devam Et',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: p.textPrimary),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: p.card,
              side: BorderSide(color: p.border),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: Text('Zaten hesabın var mı?', style: TextStyle(color: p.textSecondary))),
              TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: Text(
                  'Giriş Yap',
                  style: TextStyle(color: p.primary, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
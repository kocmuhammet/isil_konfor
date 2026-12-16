import 'package:flutter/material.dart';

import '../screens/kvkk_screen.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';

/// Giriş / kayıt / telefon ekranları için ortak iskelet:
/// güvenli alan, kaydırılabilir (klavye açılınca taşmaz), dikey ortalı içerik.
class AuthScaffold extends StatelessWidget {
  final String? title;
  final Widget child;

  const AuthScaffold({super.key, this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      appBar: title == null
          ? null
          : AppBar(
              title: Text(
                title!,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
              ),
              centerTitle: true,
            ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(horizontal: context.pagePadding + 4, vertical: 24),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Modern yuvarlatılmış marka logosu / ikonu.
class AuthLogo extends StatelessWidget {
  final IconData icon;
  final double size;

  const AuthLogo({super.key, required this.icon, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            p.primary.withValues(alpha: 0.18),
            p.primarySoft,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(color: p.primary.withValues(alpha: 0.28), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: p.primary.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Icon(icon, size: size * 0.48, color: p.primary),
    );
  }
}

/// "—— veya ——" ayracı.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Expanded(child: Divider(color: p.border, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('veya', style: TextStyle(color: p.textSecondary, fontSize: 13)),
        ),
        Expanded(child: Divider(color: p.border, thickness: 1)),
      ],
    );
  }
}

/// Göz ikonlu şifre alanı.
class PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final TextInputAction? textInputAction;
  final VoidCallback? onSubmitted;

  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Şifre',
    this.textInputAction,
    this.onSubmitted,
  });

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      textInputAction: widget.textInputAction,
      onSubmitted: widget.onSubmitted == null ? null : (_) => widget.onSubmitted!(),
      decoration: InputDecoration(
        labelText: widget.label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        suffixIcon: IconButton(
          icon: Icon(
            _obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded,
            color: p.textSecondary,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}

/// "Devam ederek ... Aydınlatma Metni'ni okuduğunuzu kabul edersiniz." satırı.
class KvkkNotice extends StatelessWidget {
  const KvkkNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KvkkScreen())),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.4),
            children: [
              const TextSpan(text: 'Devam ederek '),
              TextSpan(
                text: 'KVKK Aydınlatma Metni',
                style: TextStyle(
                  color: p.primary,
                  fontWeight: FontWeight.w600,
                  decoration: TextDecoration.underline,
                ),
              ),
              const TextSpan(text: '\'ni okuduğunuzu kabul edersiniz.'),
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
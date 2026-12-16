import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/brand_logo.dart';
import 'main_screen.dart';

class PhoneLoginScreen extends ConsumerStatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  ConsumerState<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends ConsumerState<PhoneLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _smsCodeController = TextEditingController();

  bool _isLoading = false;
  bool _codeSent = false;
  String _verificationId = '';

  @override
  void dispose() {
    _phoneController.dispose();
    _smsCodeController.dispose();
    super.dispose();
  }

  void _snack(String text, {Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: color),
    );
  }

  Future<void> _sendSms() async {
    final phoneInput = _phoneController.text.trim();
    if (phoneInput.length != 10) {
      _snack('Lütfen 10 haneli telefon numaranızı girin (Örn: 5551234567)');
      return;
    }

    setState(() => _isLoading = true);
    await ref.read(authServiceProvider).verifyPhoneNumber(
          phoneNumber: '+90$phoneInput',
          codeSent: (verificationId) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _codeSent = true;
              _verificationId = verificationId;
            });
            _snack('SMS gönderildi!');
          },
          failed: (error) {
            if (!mounted) return;
            setState(() => _isLoading = false);
            _snack(error, color: Colors.red);
          },
        );
  }

  Future<void> _verifyCode() async {
    if (_smsCodeController.text.trim().length != 6) {
      _snack('6 haneli SMS kodunu girin.');
      return;
    }
    setState(() => _isLoading = true);
    final result = await ref.read(authServiceProvider).signInWithSmsCode(
          verificationId: _verificationId,
          smsCode: _smsCodeController.text.trim(),
        );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result == 'Başarılı') {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const MainScreen()),
        (route) => false,
      );
    } else {
      _snack(result, color: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      title: 'Telefonla Giriş',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: BrandLogo(size: 96)),
          const SizedBox(height: 28),
          if (!_codeSent) ...[
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Telefon Numaranız',
                prefixText: '+90 ',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isLoading ? null : _sendSms,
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
                      'SMS Gönder',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
            ),
          ] else ...[
            TextField(
              controller: _smsCodeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: '6 Haneli SMS Kodu',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isLoading ? null : _verifyCode,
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
                      'Kodu Doğrula',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
            ),
            TextButton(
              onPressed: _isLoading
                  ? null
                  : () => setState(() {
                        _codeSent = false;
                        _smsCodeController.clear();
                      }),
              child: const Text('Numarayı değiştir'),
            ),
          ],
          const SizedBox(height: 16),
          const KvkkNotice(),
        ],
      ),
    );
  }
}
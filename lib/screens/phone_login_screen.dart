import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Rakam sınırlaması için eklendi
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';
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
  String _verificationId = ""; 

  void _sendSms() async {
    final phoneInput = _phoneController.text.trim();
    
    // Sadece 10 haneli girildiğinden emin oluyoruz
    if (phoneInput.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen 10 haneli telefon numaranızı girin (Örn: 5551234567)'))
      );
      return;
    }

    // Firebase'e yollarken başına +90 ekliyoruz
    final formattedPhone = '+90$phoneInput';

    setState(() => _isLoading = true);
    
    await ref.read(authServiceProvider).verifyPhoneNumber(
      phoneNumber: formattedPhone,
      codeSent: (verificationId) {
        setState(() {
          _isLoading = false;
          _codeSent = true;
          _verificationId = verificationId;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('SMS gönderildi!')));
      },
      failed: (error) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: Colors.red));
      },
    );
  }

  void _verifyCode() async {
    setState(() => _isLoading = true);
    
    final result = await ref.read(authServiceProvider).signInWithSmsCode(
      verificationId: _verificationId,
      smsCode: _smsCodeController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (result == "Başarılı") {
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const MainScreen()));
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Telefonla Giriş', style: TextStyle(color: Colors.white)), backgroundColor: AppColors.primaryGreen, iconTheme: const IconThemeData(color: Colors.white)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              const Icon(Icons.phone_android, size: 80, color: AppColors.primaryGreen),
              const SizedBox(height: 32),
              
              if (!_codeSent) ...[
                TextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Telefon Numaranız', 
                    prefixText: '+90 ', // Kullanıcı yazarken kutunun başında sabit durur
                    border: OutlineInputBorder()
                  ),
                  keyboardType: TextInputType.phone,
                  maxLength: 10, // Sadece 10 rakam girilmesine izin verir
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly], // Sadece rakam klavyesini zorlar
                ),
                const SizedBox(height: 16), // maxLength altındaki sayaç boşluğunu dengelemek için
                _isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _sendSms,
                        style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                        child: const Text('SMS Gönder', style: TextStyle(fontSize: 16)),
                      ),
              ] else ...[
                TextField(
                  controller: _smsCodeController,
                  decoration: const InputDecoration(labelText: '6 Haneli SMS Kodu', border: OutlineInputBorder()),
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 16),
                _isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _verifyCode,
                        style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
                        child: const Text('Kodu Doğrula', style: TextStyle(fontSize: 16)),
                      ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}
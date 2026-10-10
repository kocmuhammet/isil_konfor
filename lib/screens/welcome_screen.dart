import 'main_screen.dart';
import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'register_screen.dart';
import 'login_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import 'phone_login_screen.dart'; // <-- Bunu en üste ekleyin

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
 Widget build(BuildContext context, WidgetRef ref) { 
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      // Klavye taşmalarını ve çentik sorunlarını çözen ana zırh:
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20), // Spacer yerine güvenli sabit boşluk
              // Üst Logo / İkon Alanı
              Container(
                height: 120,
                width: 120,
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.primaryGreen.withOpacity(0.3),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.thermostat_outlined,
                  size: 60,
                  color: AppColors.primaryGreen,
                ),
              ),
              const SizedBox(height: 32),

              // Başlık Metni
              RichText(
                textAlign: TextAlign.center,
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 32,
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(text: 'Isıl Konfor\n'),
                    TextSpan(
                      text: 've Giyim Rehberi',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Alt Başlık Metni
              const Text(
                'Çevresel koşullar ve vücut verilerinize göre size en uygun giyim önerilerini sunuyoruz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppColors.textGrey),
              ),
              const SizedBox(height: 48), // Spacer yerine güvenli sabit boşluk
              // Giriş Yap Butonu
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginScreen(),
                    ),
                  );
                },
// ...
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor:
                      AppColors.primaryGreen, // Buton rengi eklendi
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Giriş Yap',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Kayıt Ol Butonu
              OutlinedButton(
                onPressed: () {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const RegisterScreen()),
  );
},
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(
                    color: AppColors.primaryGreen,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Kayıt Ol',
                  style: TextStyle(
                    fontSize: 18,
                    color: AppColors.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Veya Ayracı
              Row(
                children: [
                  Expanded(
                    child: Divider(color: Colors.grey.shade300, thickness: 1),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0),
                    child: Text(
                      'veya',
                      style: TextStyle(color: AppColors.textGrey),
                    ),
                  ),
                  Expanded(
                    child: Divider(color: Colors.grey.shade300, thickness: 1),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Google ile Devam Et Butonu
              OutlinedButton.icon(
                onPressed: () async {
                  // Google ile giriş fonksiyonunu tetikliyoruz
                  final result = await ref.read(authServiceProvider).signInWithGoogle();
                  
                  if (!context.mounted) return; // Sayfa kapandıysa işlem yapma
                  
                  if (result == "Başarılı") {
                    // Giriş başarılıysa Ana Sayfaya yönlendir
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const MainScreen()),
                    );
                  } else if (result != "İptal edildi") {
                    // Kullanıcı iptal etmediyse ama hata varsa göster
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(result), backgroundColor: Colors.red)
                    );
                  }
                },
                icon: const Icon(Icons.g_mobiledata, size: 32, color: Colors.red),
                label: const Text('Google ile Devam Et', style: TextStyle(fontSize: 16, color: AppColors.textDark)),
                // Style bloğu artık butonun parametreleri içine alındı
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: Colors.grey.shade300),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

            // ... Yukarıda Google Butonu var ...
              
              const SizedBox(height: 16), // Google butonu ile arasına boşluk

              // Telefon ile Giriş Yap Butonu
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const PhoneLoginScreen(),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.phone_android,
                  size: 32,
                  color: AppColors.primaryGreen, 
                ),
                label: const Text(
                  'Telefon ile Giriş Yap',
                  style: TextStyle(fontSize: 16, color: AppColors.textDark),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: Colors.grey.shade300),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              
              const SizedBox(height: 48), // Alt bilgilendirme alanından önceki boşluk
              // ... Aşağıda Alt Bilgilendirme Alanı (_FeatureItem vb.) devam ediyor ...


              const SizedBox(height: 48),
              // Alt Bilgilendirme Alanı - YENİLENDİ (Overflow Korumalı)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment
                      .start, // Üstten hizalama metin uzunlukları farklı olursa kaymayı önler
                  children: [
                    // Expanded eklenerek yatayda taşmaları engellendi
                    Expanded(
                      child: _FeatureItem(
                        icon: Icons.favorite_border,
                        text: 'Sağlık Verilerinizi\nTakip Edin',
                      ),
                    ),
                    Expanded(
                      child: _FeatureItem(
                        icon: Icons.cloud_outlined,
                        text: 'Hava Durumunu\nAnlık İzleyin',
                      ),
                    ),
                    Expanded(
                      child: _FeatureItem(
                        icon: Icons.checkroom_outlined,
                        text: 'Size Özel Giyim\nÖnerileri Alın',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Güvenlik Uyarısı
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 16,
                    color: AppColors.primaryGreen,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Verileriniz güvenle korunur.',
                    style: TextStyle(color: AppColors.textGrey, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 20), // Sayfa sonu esneme payı
            ],
          ),
        ),
      ),
    );
  }
}

// Alt kısımdaki üçlü özellik listesi için yardımcı Widget
class _FeatureItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primaryGreen),
        const SizedBox(height: 8),
        // FittedBox, yazının ayrılan alandan taşması durumunda fontunu otomatik küçültür
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: AppColors.textDark),
          ),
        ),
      ],
    );
  }
}

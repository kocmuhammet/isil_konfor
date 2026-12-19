import 'package:flutter/material.dart';

import '../utils/app_info.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';

/// KVKK (6698 sayılı Kanun md. 10) kapsamında aydınlatma metni.
class KvkkScreen extends StatelessWidget {
  const KvkkScreen({super.key});

  static final List<(String, String)> _sections = [
    (
      '1. Veri Sorumlusu',
      '${AppInfo.controllerName}. İletişim: ${AppInfo.contactEmail}\n\n'
          'Bu metin, ${AppInfo.appName} uygulamasının akademik bir proje (prototip) çalışması olduğu '
          'dikkate alınarak hazırlanmıştır.'
    ),
    (
      '2. İşlenen Kişisel Veriler',
      '• Kimlik ve iletişim: ad soyad, e-posta adresi, telefon numarası (telefonla giriş yapılırsa)\n'
          '• Fiziksel özellikler: doğum tarihi, cinsiyet, boy, kilo\n'
          '• Konum: hava durumu için yaklaşık GPS konumu\n'
          '• Fiziksel aktivite: telefonun adım sayar verisi\n'
          '• Sağlık verileri: nabız, kalp atış hızı değişkenliği, uyku ve aktif enerji (Google Health Connect '
          'üzerinden bağlı akıllı saatten okunan veriler), bu verilerden tahmini olarak hesaplanan vücut '
          'sıcaklığı, konfor skoru ve konfor geri bildirimleriniz (iç/dış mekân bilgisi dahil)\n'
          '• Kullanım: uygulama ayarları ve tercihleriniz\n\n'
          'Sağlık verileri 6698 sayılı Kanun kapsamında özel nitelikli kişisel veridir.'
    ),
    (
      '3. Verilerin İşlenme Amaçları',
      '• Hava koşulları ve kişisel verilere dayalı ısıl konfor analizi ve giyim önerisi sunmak\n'
          '• Çevrimiçi makine öğrenmesi modeliyle kişisel termal konfor eşiğinizi öğrenmek\n'
          '• Geçmiş konfor ve sağlık analizlerini göstermek\n'
          '• Hesabınızı yönetmek ve güvenliğini sağlamak\n'
          '• Anonimleştirilmiş verilerle akademik araştırma yapmak'
    ),
    (
      '4. Hukuki Sebepler',
      '• Uygulamanın temel işlevlerinin (konum ile hava durumu, hesap yönetimi) sunulması: sözleşmenin kurulması ve ifası\n'
          '• Sağlık verilerinin ve geçmiş kayıtlarının saklanması: açık rızanız (Kanun md. 5/1 ve md. 6/2)\n'
          '• Güvenlik: meşru menfaat'
    ),
    (
      '5. Verilerin Aktarılması',
      '• Hesap ve profil verileriniz, Google LLC tarafından sunulan Firebase hizmetlerinde (Authentication, Cloud Firestore) saklanır; sunucular yurt dışında bulunabilir.\n'
          '• Hava durumu için yalnızca yaklaşık koordinatlarınız Open-Meteo servisine gönderilir; adınız veya e-posta adresiniz gönderilmez.\n'
          '• İzin verirseniz Google Health Connect üzerinden cihaz içi sağlık verileri okunur; üçüncü taraflara reklam veya ticari amaçla aktarılmaz.'
    ),
    (
      '6. Toplama Yöntemi',
      'Verileriniz; sizin girdiğiniz formlar, telefon sensörleri ve konum servisi, Open-Meteo hava durumu servisi '
          've izin vermeniz halinde Google Health Connect üzerinden giyilebilir cihazınızdan otomatik olarak toplanır.'
    ),
    (
      '7. Saklama Süresi',
      '• Hesap ve profil verileriniz hesabınız açık olduğu sürece saklanır, hesabı sildiğinizde silinir.\n'
          '• Cihazdaki geçmiş kayıtları en fazla 120 gün tutulur; dilediğiniz zaman silebilirsiniz.'
    ),
    (
      '8. Haklarınız (Kanun md. 11)',
      'Verilerinizin işlenip işlenmediğini öğrenme, bilgi talep etme, amacına uygun kullanılıp kullanılmadığını '
          'öğrenme, aktarıldığı kişileri bilme, düzeltilmesini veya silinmesini isteme, işlemeye itiraz etme ve '
          'zarar halinde tazminat talep etme haklarına sahipsiniz.\n\n'
          'Başvurularınızı ${AppInfo.contactEmail} adresine iletebilirsiniz.'
    ),
    (
      '9. Rızayı Geri Çekme',
      'Açık rızanızı Profil > Veri ve Gizlilik ekranından dilediğiniz zaman geri çekebilirsiniz. '
          'Rıza geri çekildiğinde yeni geçmiş kaydı yapılmaz; mevcut kayıtlarınızı aynı ekrandan silebilirsiniz.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Aydınlatma Metni',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            Text(
              'Kişisel Verilerin Korunması Aydınlatma Metni',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: p.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Sürüm: ${AppInfo.kvkkVersion}',
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
            const SizedBox(height: 16),
            for (final s in _sections) ...[
              Text(
                s.$1,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: p.primary),
              ),
              const SizedBox(height: 6),
              Text(
                s.$2,
                style: TextStyle(fontSize: 13, height: 1.5, color: p.textPrimary),
              ),
              const SizedBox(height: 18),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_info.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const List<(String, String)> _faq = [
    (
      'Konfor skoru nasıl hesaplanıyor?',
      'Hava servisinin hissedilen sıcaklığı (nem ve rüzgar dahil) esas alınır; nabzınız yüksekse vücut ısı '
          'üretimi arttığı için etkin sıcaklık yükseltilir. 22 °C ideal kabul edilir ve etkin sıcaklık idealden '
          'uzaklaştıkça skor düşer. Yüksek UV, kötü hava kalitesi ve yağış ek puan kırar. Yöntem, ASHRAE 55 '
          'standardındaki konfor bölgesi mantığına dayanır.'
    ),
    (
      'Akıllı saat verileri gerçek mi?',
      'Hayır. Nabız, vücut ısısı, HRV ve uyku verileri şimdilik simülasyondur; telefonla yürüdükçe '
          'nabız yükselecek şekilde adım temposuna tepki verir. Gerçek akıllı saat bağlantısı projenin son aşamasında eklenecek.'
    ),
    (
      'Adım sayısı neden 0 görünüyor?',
      'Adım sayar için "Fiziksel aktivite" izni gerekir. Profil > Uygulama Ayarları > İzinler bölümünden '
          'izni kontrol edin. Bazı telefonlarda adım sensörü bulunmaz. Adımlar, uygulama yüklendikten sonra atılan adımlardan sayılır.'
    ),
    (
      'Konum neden isteniyor?',
      'Bulunduğunuz yerin hava durumunu, UV ve hava kalitesini getirmek için. Yalnızca yaklaşık koordinatlar '
          'hava servisine gönderilir.'
    ),
    (
      'Geçmiş ekranındaki bazı veriler neden örnek?',
      'Uygulamayı yeni kullanmaya başladığınızda kayıt olmayan günler örnek (simülasyon) veriyle gösterilir ve '
          'bu açıkça belirtilir. Kullandıkça gerçek kayıtlar bu verinin yerini alır. Dilerseniz '
          'Uygulama Ayarları\'ndan örnek veriyi kapatabilirsiniz.'
    ),
    (
      'Verilerim nerede saklanıyor?',
      'Hesap ve profil bilgileriniz Firebase (Google) üzerinde, geçmiş kayıtları ise yalnızca telefonunuzda '
          'saklanır. Ayrıntılar için Veri ve Gizlilik > KVKK Aydınlatma Metni bölümüne bakın.'
    ),
    (
      'Hesabımı nasıl silerim?',
      'Profil > Veri ve Gizlilik > Hesabımı ve verilerimi sil. Güvenlik gereği yakın zamanda giriş yapmanız istenebilir.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Yardım ve Destek',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Sık Sorulan Sorular',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: p.textSecondary),
              ),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: Column(
                  children: [
                    for (var i = 0; i < _faq.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: p.border),
                      ExpansionTile(
                        tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        expandedCrossAxisAlignment: CrossAxisAlignment.start,
                        title: Text(
                          _faq[i].$1,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.textPrimary),
                        ),
                        children: [
                          Text(
                            _faq[i].$2,
                            style: TextStyle(fontSize: 13, height: 1.5, color: p.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'Bize Ulaşın',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: p.textSecondary),
              ),
            ),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.mail_outline, color: p.primary),
                title: Text(AppInfo.contactEmail, style: TextStyle(color: p.textPrimary, fontSize: 14)),
                subtitle: Text(
                  'Dokunarak e-posta adresini kopyalayın',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                onTap: () async {
                  await Clipboard.setData(const ClipboardData(text: AppInfo.contactEmail));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('E-posta adresi kopyalandı.')),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${AppInfo.appName} ${AppInfo.version}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: p.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Hava verisi ile kişisel verileri birleştirerek ısıl konfor tahmini ve giyim önerisi '
                    'sunan bir mobil karar destek sistemi prototipidir. Sağlık tavsiyesi niteliği taşımaz.',
                    style: TextStyle(fontSize: 12.5, height: 1.45, color: p.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kaynaklar: ASHRAE Standard 55; Fanger, P. O. (1970) Thermal Comfort.',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

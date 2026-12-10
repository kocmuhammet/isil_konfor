import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';
import 'feedback_screen.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Yardım ve Kullanım Rehberi',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: p.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: context.pagePadding,
            vertical: 12,
          ),
          children: [
            const InfoNote(
              icon: Icons.help_outline,
              text:
                  'Isıl Konfor; çevresel hava verileri, fiziksel profil bilgileriniz ve günlük aktivite düzeyinizi birleştirerek size özel termal konfor analizi ve giyim önerisi sunar.',
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    icon: Icons.route_outlined,
                    color: Colors.green,
                    title: 'Uygulama Nasıl Kullanılır?',
                  ),
                  const SizedBox(height: 12),
                  const _HelpStep(
                    step: '1',
                    title: 'Profil Bilgilerinizi Tamamlayın',
                    description:
                        'Profil sekmesinden yaş, cinsiyet, boy ve kilo bilgilerinizi girin. Bu değerler bazal metabolizma ve vücut kitle indeksi (BMI) hesabında kullanılır.',
                  ),
                  const _HelpStep(
                    step: '2',
                    title: 'Canlı Hava ve Çevre Verilerini Takip Edin',
                    description:
                        'Ana Sayfa üzerinden bulunduğunuz konumun sıcaklık, hissedilen sıcaklık, nem, rüzgâr, UV indeksi ve hava kalitesi değerlerini anlık görüntüleyin.',
                  ),
                  const _HelpStep(
                    step: '3',
                    title: 'Yapay Zeka Giyim Önerilerini İnceleyin',
                    description:
                        'Öneriler sekmesinde mevcut ısıl stres düzeyinize göre üst giyim, dış katman, alt giyim ve aksesuar tavsiyelerini nedenleriyle birlikte görün.',
                  ),
                  const _HelpStep(
                    step: '4',
                    title: 'Kişisel Konfor Geri Bildirimi Verin',
                    description:
                        'Ana Sayfa üzerindeki "Kişisel Konfor Durumu" kartından o an nasıl hissettiğinizi seçerek öneri algoritmasının size uyum sağlamasına yardımcı olun.',
                  ),
                  const _HelpStep(
                    step: '5',
                    title: 'Sağlık ve Geçmiş Sekmelerini Kullanın',
                    description:
                        'Günlük, haftalık ve aylık adım, nabız, ortam sıcaklığı ve konfor skoru değişimlerinizi grafikler üzerinden izleyin.',
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    icon: Icons.thermostat_outlined,
                    color: Colors.orange,
                    title: 'Isıl Konfor Skoru Nedir?',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '0 ile 100 arasında hesaplanan ısıl konfor skoru, çevresel koşullar ile vücudunuzun ısı dengesi arasındaki uyumu gösterir:',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _BulletRow(
                    title: '80 – 100 (İdeal Konfor):',
                    text: 'Ortam koşulları dengelidir; standart mevsimlik kıyafetler yeterlidir.',
                  ),
                  const _BulletRow(
                    title: '50 – 79 (Hafif Isıl Stres):',
                    text: 'Hafif serinlik veya sıcaklık artışı vardır; nefes alabilen veya ince ek katman önerilir.',
                  ),
                  const _BulletRow(
                    title: '0 – 49 (Yüksek Isıl Stres):',
                    text: 'Belirgin soğuk veya sıcak stresi bulunur; rüzgâr kesen katmanlı giyim ya da yüksek UV/ısı koruması gerekir.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    icon: Icons.quiz_outlined,
                    color: Colors.blueAccent,
                    title: 'Sıkça Sorulan Sorular',
                  ),
                  const SizedBox(height: 8),
                  const _FaqTile(
                    question: 'Konum izni neden gereklidir?',
                    answer:
                        'Bulunduğunuz ilçeye ait anlık sıcaklık, nem, rüzgâr hızı, UV indeksi ve hava kalitesi verilerini otomatik çekebilmek için konum bilgisi kullanılır.',
                  ),
                  const _FaqTile(
                    question: 'Adım sayar ve akıllı saat verileri nasıl çalışır?',
                    answer:
                        'Uygulama varsayılan olarak telefonunuzun dahili adım sensörünü kullanır. İsteğe bağlı olarak Profil > Saat Bağla bölümünden Google Health Connect izni vererek uyumlu akıllı saat verilerinizi de eşitleyebilirsiniz.',
                  ),
                  const _FaqTile(
                    question: 'Bazı değerlerin yanında neden "Tahmini" yazıyor?',
                    answer:
                        'Kullandığınız cihaz veya saatte cilt sıcaklığı gibi doğrudan donanım sensörü bulunmadığında, ilgili metrikler dinlenik nabız ve çevresel veriler üzerinden hesaplanan tahmini değerlerle gösterilir.',
                  ),
                  const _FaqTile(
                    question: 'Bildirimleri ve hedefleri nasıl düzenlerim?',
                    answer:
                        'Profil sekmesindeki "Bildirim Ayarları" ve "Hedefleri Düzenle" menülerinden günlük adım hedefinizi ve hava/konfor uyarılarını özelleştirebilirsiniz.',
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _SectionHeader(
                    icon: Icons.support_agent_outlined,
                    color: Colors.purple,
                    title: 'Destek ve Geri Bildirim',
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Teknik destek, hata bildirimi, geliştirme önerileri ve akademik iş birliği talepleriniz için doğrudan iletişime geçebilir veya uygulama içi geri bildirim formunu kullanabilirsiniz.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      await Clipboard.setData(
                        const ClipboardData(text: 'isilkonfor.app@gmail.com'),
                      );
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('E-posta adresi panoya kopyalandı.'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.purple.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.purple.withOpacity(0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mail_outline,
                            color: Colors.purple,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Geliştirici İletişim',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'isilkonfor.app@gmail.com',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.copy_rounded,
                            size: 18,
                            color: p.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FeedbackScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.rate_review_outlined, size: 18),
                      label: const Text('Uygulama İçi Geri Bildirim Gönder'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.purple,
                        side: BorderSide(
                          color: Colors.purple.withOpacity(0.4),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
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

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;

  const _SectionHeader({
    required this.icon,
    required this.color,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _HelpStep extends StatelessWidget {
  final String step;
  final String title;
  final String description;
  final bool isLast;

  const _HelpStep({
    required this.step,
    required this.title,
    required this.description,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            backgroundColor: Colors.green.withOpacity(0.16),
            child: Text(
              step,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  final String title;
  final String text;

  const _BulletRow({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 12.5, height: 1.4, color: p.textSecondary),
          children: [
            TextSpan(
              text: '• $title ',
              style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary),
            ),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;
  final bool isLast;

  const _FaqTile({
    required this.question,
    required this.answer,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 10),
            title: Text(
              question,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  answer,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast) Divider(height: 1, color: p.textSecondary.withOpacity(0.15)),
      ],
    );
  }
}
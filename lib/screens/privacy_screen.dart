import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/settings_provider.dart';
import '../services/consent_service.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/common_widgets.dart';

class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  late bool _consentAccepted;

  @override
  void initState() {
    super.initState();
    _consentAccepted = ref.read(consentServiceProvider).hasAcceptedConsent;
  }

  Future<void> _onConsentChanged(bool value) async {
    await ref.read(consentServiceProvider).setConsentAccepted(value);
    ref.invalidate(consentProvider);
    if (!mounted) return;
    setState(() => _consentAccepted = value);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value
              ? 'Veri işleme açık rızanız onaylandı.'
              : 'Veri işleme açık rızanız geri çekildi.',
        ),
      ),
    );
  }

  Future<void> _confirmAndClearLocalHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yerel Geçmiş Verileri Silinsin mi?'),
        content: const Text(
          'Cihazınızda saklanan konfor geri bildirimleri ve geçmiş ölçüm kayıtları temizlenecektir. Açık rıza tercihiniz korunur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final prefs = ref.read(sharedPreferencesProvider);
    final keysToRemove = prefs
        .getKeys()
        .where((k) => k != 'kvkk_health_consent_accepted_v1')
        .toList();
    for (final k in keysToRemove) {
      await prefs.remove(k);
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yerel geçmiş ve önbellek verileri temizlendi.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Veri ve Gizlilik (KVKK)',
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
              icon: Icons.verified_user_outlined,
              text:
                  '6698 sayılı Kişisel Verilerin Korunması Kanunu (KVKK) kapsamında verileriniz yalnızca kişiselleştirilmiş ısıl konfor analizi ve giyim önerisi üretmek amacıyla işlenir.',
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.shield_outlined,
                          color: Colors.green,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Açık Rıza ve Veri İşleme İzni',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _consentAccepted,
                    activeColor: Colors.green,
                    onChanged: _onConsentChanged,
                    title: Text(
                      'Sağlık, Aktivite ve Konfor Verisi İşleme Rızası',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      _consentAccepted
                          ? 'Onaylı: Konum, aktivite ve konfor geri bildirimleriniz kişiselleştirme için işleniyor.'
                          : 'Kapalı: Rızanızı dilediğiniz zaman buradan tekrar verebilirsiniz.',
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '1. İşlenen Veri Kategorileri',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const _PrivacyItem(
                    title: 'Profil ve Fiziksel Ölçümler:',
                    body:
                        'Yaş, cinsiyet, boy, kilo ve vücut kitle indeksi (BMI) bilgileri metabolik ısı üretimi hesabında kullanılır.',
                  ),
                  const _PrivacyItem(
                    title: 'Konum ve Çevresel Koşullar:',
                    body:
                        'Anlık GPS koordinatlarınız yalnızca yerel sıcaklık, nem, rüzgâr, UV indeksi ve hava kalitesi verilerini almak için sorgulanır.',
                  ),
                  const _PrivacyItem(
                    title: 'Aktivite ve Biyometrik Veriler:',
                    body:
                        'Telefon adım sensörü verileri ile izin vermeniz halinde Google Health Connect üzerinden okunan adım, nabız ve kalori verileri işlenir.',
                  ),
                  const _PrivacyItem(
                    title: 'Konfor Geri Bildirimleri:',
                    body:
                        'Uygulama içinde işaretlediğiniz termal his (üşüme / ideal / sıcaklık) kayıtları kişisel konfor profilinizi iyileştirmek için saklanır.',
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
                  Text(
                    '2. Veri Saklama, Güvenlik ve Paylaşım',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '• Günlük ölçüm ve tercihleriniz öncelikle cihazınızda yerel olarak saklanır; oturum açmanız durumunda hesap senkronizasyonu için şifreli bulut altyapısı kullanılır.\n'
                    '• Kişisel ve biyometrik verileriniz reklam veya ticari amaçlarla üçüncü taraflara satılmaz ve paylaşılmaz.\n'
                    '• Bu uygulama akademik araştırma ve geliştirme kapsamında tasarlanmış bir karar destek prototipidir; tıbbi tanı veya tedavi amacı taşımaz.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '3. KVKK Kapsamındaki Haklarınız',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'KVKK Madde 11 uyarınca verilerinizin işlenip işlenmediğini öğrenme, düzeltme, açık rızanızı geri çekme ve kayıtlarınızın silinmesini talep etme hakkına sahipsiniz.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _confirmAndClearLocalHistory,
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      label: const Text(
                        'Yerel Geçmiş Verilerini Temizle',
                        style: TextStyle(color: Colors.redAccent),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.redAccent),
                        padding: const EdgeInsets.symmetric(vertical: 12),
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

class _PrivacyItem extends StatelessWidget {
  final String title;
  final String body;
  final bool isLast;

  const _PrivacyItem({
    required this.title,
    required this.body,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: RichText(
        text: TextSpan(
          style: TextStyle(fontSize: 12.5, height: 1.45, color: p.textSecondary),
          children: [
            TextSpan(
              text: '• $title ',
              style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary),
            ),
            TextSpan(text: body),
          ],
        ),
      ),
    );
  }
}
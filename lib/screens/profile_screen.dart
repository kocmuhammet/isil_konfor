import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Riverpod importu
import '../providers/location_provider.dart'; // Konum importu
import '../utils/constants.dart'; // (Eğer renkler vs. için kullanıyorsan)
import '../services/auth_service.dart';
import 'welcome_screen.dart';

// 1. StatelessWidget yerine ConsumerWidget yazıyoruz
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  // 2. build metodunun içine "WidgetRef ref" parametresini ekliyoruz
  Widget build(BuildContext context, WidgetRef ref) {
    // Artık 'ref' kelimesi tanındığı için hata vermeyecek
    final locationAsyncValue = ref.watch(locationNameProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        title: const Text(
          'Profil',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.settings_outlined,
              color: AppColors.textDark,
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Kullanıcı Bilgi Kartı
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.lightGreen.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  // Profil Fotoğrafı (Yer tutucu)
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      Container(
                        height: 80,
                        width: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.teal.shade100,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(
                          Icons.person,
                          size: 50,
                          color: Colors.teal,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt_outlined,
                          size: 16,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Muhammet KOÇ',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        const Text(
                          'kocm1921@gmail.com',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textGrey,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: AppColors.textGrey,
                            ),
                            const SizedBox(width: 4),
                            const Expanded(
                              child: Text(
                                'Üye Olma Tarihi',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ),
                            Text(
                              '08 Temmuz 2026',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: AppColors.textGrey,
                            ),
                            const SizedBox(width: 4),
                            const Expanded(
                              child: Text(
                                'Konum',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textGrey,
                                ),
                              ),
                            ),
                            locationAsyncValue.when(
                              data: (locationName) => Text(
                                locationName,
                                style: const TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 14,
                                ),
                              ),
                              loading: () => const Text(
                                'Konum aranıyor...',
                                style: TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 14,
                                ),
                              ),
                              error: (err, stack) => const Text(
                                'Konum bulunamadı',
                                style: TextStyle(
                                  color: AppColors.textGrey,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Kişisel Bilgiler
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.person_outline,
                            color: AppColors.primaryGreen,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Kişisel Bilgiler',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Text(
                            'Düzenle',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.primaryGreen,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.edit_outlined,
                            size: 14,
                            color: Colors.green.shade700,
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildInfoRow(Icons.calendar_month, 'Yaş', '24'),
                  const Divider(height: 16),
                  _buildInfoRow(Icons.transgender, 'Cinsiyet', 'Erkek'),
                  const Divider(height: 16),
                  _buildInfoRow(Icons.height, 'Boy', '188 cm'),
                  const Divider(height: 16),
                  _buildInfoRow(Icons.monitor_weight_outlined, 'Kilo', '83 kg'),
                  const Divider(height: 16),
                  _buildInfoRowWithSpecialValue(
                    Icons.speed,
                    'Vücut Kitle İndeksi (BMI)',
                    '22.7 ',
                    '(Normal)',
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.thermostat_outlined,
                            size: 20,
                            color: AppColors.primaryGreen,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Termal Hassasiyet',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Text(
                            'Orta',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGrey,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_ios,
                            size: 12,
                            color: Colors.grey.shade400,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Hedeflerim
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.track_changes, color: AppColors.primaryGreen),
                    SizedBox(width: 8),
                    Text(
                      'Hedeflerim',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                Text(
                  'Hedefleri Düzenle',
                  style: TextStyle(fontSize: 12, color: Colors.green.shade700),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildGoalCard(
                  Icons.favorite_border,
                  'Daha İyi Konfor',
                  'İdeal ısıl konforu korumak',
                ),
                const SizedBox(width: 8),
                _buildGoalCard(
                  Icons.directions_run,
                  'Sağlıklı Yaşam',
                  'Sağlık verilerini optimize etmek',
                ),
                const SizedBox(width: 8),
                _buildGoalCard(
                  Icons.checkroom,
                  'Doğru Giyim',
                  'Hava koşullarına uygun giyim tercihleri',
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Ayarlar Listesi
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildSettingsTile(
                    Icons.notifications_none,
                    'Bildirim Ayarları',
                  ),
                  const Divider(height: 1, indent: 40),
                  _buildSettingsTile(Icons.shield_outlined, 'Veri ve Gizlilik'),
                  const Divider(height: 1, indent: 40),
                  _buildSettingsTile(
                    Icons.settings_outlined,
                    'Uygulama Ayarları',
                  ),
                  const Divider(height: 1, indent: 40),
                  _buildSettingsTile(Icons.help_outline, 'Yardım ve Destek'),
                  const Divider(height: 1, indent: 40),
                  ListTile(
                    leading: const Icon(
                      Icons.info_outline,
                      color: AppColors.primaryGreen,
                    ),
                    title: const Text(
                      'Hakkında',
                      style: TextStyle(fontSize: 14),
                    ),
                    trailing: const Text(
                      'v1.0.0',
                      style: TextStyle(fontSize: 12, color: AppColors.textGrey),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Çıkış Yap Butonu
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
  // 1. Firebase'den güvenli bir şekilde çıkış yapıyoruz
  await ref.read(authServiceProvider).signOut();

  // 2. Kullanıcıyı WelcomeScreen'e yönlendirip tüm sayfa geçmişini siliyoruz
  // (Böylece telefondaki "Geri" tuşuna basarak tekrar uygulamaya giremez)
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (context) => const WelcomeScreen()),
    (route) => false, // Arkada açık kalan tüm sayfaları yok eder
  );
},
                icon: const Icon(Icons.logout, color: Colors.redAccent),
                label: const Text(
                  'Çıkış Yap',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: BorderSide(color: Colors.redAccent.withOpacity(0.2)),
                  backgroundColor: Colors.redAccent.withOpacity(0.05),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 40), // Alt çubuk için boşluk
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
        ),
      ],
    );
  }

  Widget _buildInfoRowWithSpecialValue(
    IconData icon,
    String title,
    String value1,
    String value2,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryGreen),
            const SizedBox(width: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 12, color: AppColors.textDark),
            ),
          ],
        ),
        Row(
          children: [
            Text(
              value1,
              style: const TextStyle(fontSize: 12, color: AppColors.textGrey),
            ),
            Text(
              value2,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.green.shade700,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildGoalCard(IconData icon, String title, String subtitle) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9, color: AppColors.textGrey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTile(IconData icon, String title) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primaryGreen),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 14,
        color: Colors.grey.shade400,
      ),
      onTap: () {},
    );
  }
}

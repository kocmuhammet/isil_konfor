import 'package:flutter/material.dart';
import '../utils/constants.dart';

class RecommendationsScreen extends StatelessWidget {
  const RecommendationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        title: const Text(
          'Yapay Zeka Önerisi',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline, color: AppColors.textDark),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst Skor Kartı
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    height: 80,
                    width: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryGreen,
                        width: 6,
                      ),
                    ),
                    child: const Icon(
                      Icons.sentiment_very_satisfied,
                      size: 50,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Konfor Durumu',
                              style: TextStyle(
                                color: AppColors.textGrey,
                                fontSize: 12,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Skor: 86/100',
                                style: TextStyle(
                                  color: AppColors.primaryGreen,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Text(
                          'ideal',
                          style: TextStyle(
                            color: AppColors.primaryGreen,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'Mevcut koşullar sizin için konforlu. Önerilen giyime devam edebilirsiniz.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Mevcut Çevresel Koşullar
            const Text(
              'Mevcut Çevresel Koşullar',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildEnvCard(
                  'Sıcaklık',
                  '24°C',
                  Icons.thermostat,
                  Colors.teal,
                ),
                _buildEnvCard('Nem', '%55', Icons.water_drop, Colors.blue),
                _buildEnvCard('Rüzgar', '12 km/sa', Icons.air, Colors.purple),
                _buildEnvCard(
                  'UV İndeksi',
                  '5 (Orta)',
                  Icons.wb_sunny,
                  Colors.orange,
                ),
                _buildEnvCard('Hava Kalitesi', 'İyi', Icons.eco, Colors.green),
              ],
            ),
            const SizedBox(height: 24),

            // Giyim Önerisi
            const Text(
              'Giyim Önerisi',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // HATAYI ÇÖZEN KISIM: Her birini Expanded içine aldık
                      Expanded(
                        child: _buildClothingItem(
                          'İnce Mont',
                          'assets/images/mont.jpg',
                        ),
                      ),
                      Expanded(
                        child: _buildClothingItem(
                          'Uzun Kollu Tişört',
                          'assets/images/tisort.jpg',
                        ),
                      ),
                      Expanded(
                        child: _buildClothingItem(
                          'Uzun Pantolon',
                          'assets/images/pantolon.jpg',
                        ),
                      ),
                      Expanded(
                        child: _buildClothingItem(
                          'Spor Ayakkabı',
                          'assets/images/ayakkabi.jpg',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Neden Bu Öneri?',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(height: 8),
                        Icon(Icons.psychology, color: AppColors.primaryGreen),
                        SizedBox(height: 8),
                        Text(
                          'Hava sıcaklığı, nem oranı, rüzgar hızı ve sağlık verilerinize göre vücut ısınızı dengeleyecek ideal giyim kombinini öneriyoruz.',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Risk Durumu
            Row(
              children: [
                Expanded(
                  child: Container(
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
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.primaryGreen,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Risk Seviyesi',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textGrey,
                              ),
                            ),
                            Text(
                              'Düşük',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryGreen,
                              ),
                            ),
                            Text(
                              'Risk bulunmuyor.',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textDark,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.wb_sunny_outlined, color: Colors.orange),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Dikkat Edilmesi Gerekenler',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Öğle saatlerinde UV ışınları orta seviyededir. Güneş kremi kullanmanız önerilir.',
                                style: TextStyle(fontSize: 9),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnvCard(String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 8),
        Text(
          title,
          style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }

  // Artık IconData yerine görselin dosya yolunu (String) alıyor
  Widget _buildClothingItem(String name, String imagePath) {
    return Column(
      children: [
        Container(
          height: 60,
          width: 60,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          // Hata vermemesi için eğer görsel yoksa yerine ikon gösteren ufak bir kontrol ekledik
          child: Image.asset(
            imagePath,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.checkroom, color: AppColors.textGrey),
          ),
        ),
        const SizedBox(height: 8),
        const Icon(Icons.check_circle, color: AppColors.primaryGreen, size: 16),
        const SizedBox(height: 4),
        SizedBox(
          width: 60,
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9),
            maxLines: 2,
          ),
        ),
      ],
    );
  }
} // RecommendationsScreen sınıfının kapanış parantezi (Bu çok önemli!)

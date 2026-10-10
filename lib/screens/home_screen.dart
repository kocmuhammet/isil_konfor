import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart'; // <-- BUNU BURAYA EKLİYORUZ
import '../utils/constants.dart';
import '../providers/health_provider.dart';
import '../providers/weather_provider.dart';
import '../providers/location_provider.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Sağlayıcıdaki anlık kalp atış hızını okuyoruz
    final heartRate = ref.watch(heartRateProvider);
    // İnternetten gelecek hava durumunu dinliyoruz (Yükleniyor, Hata, veya Veri durumlarında olabilir)
    final weatherAsyncValue = ref.watch(weatherProvider);

    final locationAsyncValue = ref.watch(locationNameProvider);

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Üst Başlık (Kullanıcı Bilgisi ve Bildirim)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.menu, color: AppColors.textDark),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Merhaba, Muhammet 👋',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 14,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 4),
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
                    ],
                  ),
                  const Icon(
                    Icons.notifications_none,
                    color: AppColors.textDark,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Dış Hava Durumu Kartı
              weatherAsyncValue.when(
                loading: () => const SizedBox(
                  height: 180,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryGreen,
                    ),
                  ),
                ),
                error: (error, stack) => Container(
                  height: 180,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Veri alınamadı: $error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                data: (weather) => Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.teal.shade300, Colors.teal.shade100],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Dış Hava Durumu (Canlı)',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // YENİ: Column'u Expanded içine aldık
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${weather.temperature.round()}°C',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  weather.description,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.cloud,
                            color: Colors.white.withOpacity(0.9),
                            size: 64,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildWeatherDetailItem(
                            Icons.thermostat,
                            'Hissedilen',
                            '${weather.feelsLike.round()}°C',
                          ),
                          _buildWeatherDetailItem(
                            Icons.water_drop,
                            'Nem',
                            '%${weather.humidity}',
                          ),
                          _buildWeatherDetailItem(
                            Icons.air,
                            'Rüzgar',
                            '${(weather.windSpeed * 3.6).round()} km/sa',
                          ), // m/s'yi km/sa'ya çevirdik
                          _buildWeatherDetailItem(
                            Icons.wb_sunny,
                            'UV İndeksi',
                            '5 (Orta)',
                          ), // API ücretsiz sürümde UV vermediği için sabit
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Canlı Sağlık Verileriniz
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Canlı Sağlık Verileriniz',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  Text(
                    'Detaylar >',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // '72' yerine heartRate.toString() yazıyoruz!
                  _buildDataCard(
                    'Kalp Atış Hızı',
                    heartRate.toString(),
                    'bpm',
                    Icons.favorite,
                    Colors.redAccent,
                  ),
                  _buildDataCard(
                    'Vücut Sıcaklığı',
                    '36.5',
                    '°C',
                    Icons.device_thermostat,
                    Colors.blueAccent,
                  ),
                  _buildDataCard(
                    'HRV',
                    '45',
                    'ms',
                    Icons.monitor_heart,
                    Colors.green,
                  ),
                  _buildDataCard(
                    'Adım Sayısı',
                    '5.210',
                    'adım',
                    Icons.directions_walk,
                    Colors.orange,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Çevresel Veriler
              const Text(
                'Çevresel Veriler',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildDataCard(
                    'Hava Kalitesi',
                    'İyi',
                    'AQI 38',
                    Icons.eco,
                    Colors.green,
                  ),
                  _buildDataCard(
                    'Nem Oranı',
                    '%55',
                    '',
                    Icons.water_drop,
                    Colors.blue,
                  ),
                  _buildDataCard(
                    'Rüzgar Hızı',
                    '12',
                    'km/sa',
                    Icons.air,
                    Colors.purpleAccent,
                  ),
                  _buildDataCard(
                    'Basınç',
                    '1013',
                    'hPa',
                    Icons.compress,
                    Colors.brown,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Alt Durum Kartı
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryGreen,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Konforlu bir gün geçiriyorsunuz!',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Mevcut hava koşulları ve sağlık verilerinize göre şu an için ideal bir termal konfor durumundasınız.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textGrey,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: AppColors.textGrey,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          try {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Konum aranıyor... Lütfen bekleyin."),
              ),
            );

            // İzin isteğini manuel olarak tetikliyoruz
            LocationPermission permission =
                await Geolocator.requestPermission();

            if (permission == LocationPermission.whileInUse ||
                permission == LocationPermission.always) {
              Position position = await Geolocator.getCurrentPosition();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("BAŞARILI! Enlem: ${position.latitude}"),
                  backgroundColor: Colors.green,
                ),
              );
              ref.invalidate(weatherProvider);
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("İZİN REDDEDİLDİ: $permission"),
                  backgroundColor: Colors.red,
                ),
              );
            }
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("HATA BULDUM: $e"),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 5),
              ),
            );
          }
        },
        backgroundColor: Colors.blue,
        child: const Icon(Icons.location_searching, color: Colors.white),
      ),
    ); // <-- Scaffold'un kapanış parantezi
  }

  // Hava durumu kartı içindeki ufak detaylar için yardımcı widget
  Widget _buildWeatherDetailItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 10),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // Sağlık ve Çevresel veriler için kare kart yapısı yardımcı widget'ı
  Widget _buildDataCard(
    String title,
    String value,
    String unit,
    IconData icon,
    Color iconColor,
  ) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.05),
              spreadRadius: 1,
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            // HATAYI ÇÖZEN KISIM: FittedBox ekledik
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                  if (unit.isNotEmpty)
                    Text(
                      ' $unit',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textGrey,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'; // Riverpod eklendi
import '../utils/constants.dart';
import '../providers/history_provider.dart'; // Yeni sağlayıcımız eklendi
import 'dart:math'; // Rastgele sayılar için

// StatefulWidget yerine ConsumerStatefulWidget kullanıyoruz
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

// State yerine ConsumerState kullanıyoruz
class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  int _selectedTabIndex = 1;

  @override
  Widget build(BuildContext context) {
    // 1. Haftalık skorları Riverpod'dan okuyoruz
    final weeklyScores = ref.watch(weeklyScoresProvider);

    // 2. Ortalamayı otomatik olarak hesaplıyoruz
    final averageScore =
        (weeklyScores.reduce((a, b) => a + b) / weeklyScores.length).round();

    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        title: const Text(
          'Geçmiş Analizler',
          style: TextStyle(
            color: AppColors.textDark,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.menu, color: AppColors.textDark),
          onPressed: () {},
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.calendar_month_outlined,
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
            // Üst Sekmeler
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  _buildTabButton('Gün', 0),
                  _buildTabButton('Hafta', 1),
                  _buildTabButton('Ay', 2),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tarih Seçici
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: AppColors.primaryGreen,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '13 Mayıs – 19 Mayıs 2024',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          'Son 7 gün',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.chevron_left, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.chevron_right, size: 20),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Ortalama Konfor Skoru Kartı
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Text(
                            'Ortalama Konfor Skoru ',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppColors.textDark,
                            ),
                          ),
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: AppColors.textGrey,
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.arrow_upward,
                                  color: Colors.green,
                                  size: 12,
                                ),
                                Text(
                                  ' 8%',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Geçen haftaya göre',
                              style: TextStyle(
                                fontSize: 9,
                                color: AppColors.textGrey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // Önceden '76' yazan yeri dinamik değişkenimizle değiştirdik:
                      Text(
                        '$averageScore',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      const Text(
                        '/100  ',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        'İyi',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Çizgi Grafik Alanı
                  SizedBox(
                    height: 120,
                    // Grafiğe Riverpod'dan aldığımız listeyi gönderiyoruz
                    child: _buildAreaChart(weeklyScores),
                  ),
                  const SizedBox(height: 8),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '13 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        '14 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        '15 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        '16 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        '17 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        '18 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                      Text(
                        '19 May',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Günlere Göre Özet Listesi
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Günlere Göre Özet',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Tarih',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'Skor',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'Durum',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'Sıcaklık',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text(
                          'Adım',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(),
                  _buildSummaryRow(
                    '13 Mayıs Pazartesi',
                    '68/100',
                    'Orta',
                    Colors.orange,
                    '36.4 °C',
                    '4.320',
                  ),
                  _buildSummaryRow(
                    '14 Mayıs Salı',
                    '72/100',
                    'İyi',
                    Colors.green,
                    '36.5 °C',
                    '5.210',
                  ),
                  _buildSummaryRow(
                    '15 Mayıs Çarşamba',
                    '75/100',
                    'İyi',
                    Colors.green,
                    '36.6 °C',
                    '6.105',
                  ),
                  _buildSummaryRow(
                    '16 Mayıs Perşembe',
                    '80/100',
                    'İyi',
                    Colors.green,
                    '36.7 °C',
                    '7.845',
                  ),
                  _buildSummaryRow(
                    '17 Mayıs Cuma',
                    '78/100',
                    'İyi',
                    Colors.green,
                    '36.6 °C',
                    '6.532',
                  ),
                  _buildSummaryRow(
                    '18 Mayıs Cumartesi',
                    '82/100',
                    'İyi',
                    Colors.green,
                    '36.5 °C',
                    '8.312',
                  ),
                  _buildSummaryRow(
                    '19 Mayıs Pazar',
                    '71/100',
                    'Orta',
                    Colors.orange,
                    '36.4 °C',
                    '4.876',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Alt İkili Kart Grubu
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 180,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Konfor Skoru Dağılımı',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                flex: 1,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    PieChart(
                                      PieChartData(
                                        sectionsSpace: 2,
                                        centerSpaceRadius: 24,
                                        sections: [
                                          PieChartSectionData(
                                            color: Colors.green,
                                            value: 57,
                                            title: '',
                                            radius: 12,
                                          ),
                                          PieChartSectionData(
                                            color: Colors.orange,
                                            value: 29,
                                            title: '',
                                            radius: 12,
                                          ),
                                          PieChartSectionData(
                                            color: Colors.red,
                                            value: 14,
                                            title: '',
                                            radius: 12,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Text(
                                      '57%',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildLegendItem(
                                      Colors.green,
                                      'İyi (70-100)',
                                      '57%',
                                    ),
                                    const SizedBox(height: 4),
                                    _buildLegendItem(
                                      Colors.orange,
                                      'Orta (40-70)',
                                      '29%',
                                    ),
                                    const SizedBox(height: 4),
                                    _buildLegendItem(
                                      Colors.red,
                                      'Kötü (0-40)',
                                      '14%',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    height: 180,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'En Konforsuz Zamanlar',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildUncomfortableTimeRow(
                          '13 Mayıs Pazartesi',
                          '09:00 - 11:00',
                          '48',
                        ),
                        const Divider(height: 12),
                        _buildUncomfortableTimeRow(
                          '19 Mayıs Pazar',
                          '14:00 - 16:00',
                          '52',
                        ),
                        const Divider(height: 12),
                        _buildUncomfortableTimeRow(
                          '14 Mayıs Salı',
                          '12:00 - 13:00',
                          '55',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Alt Değerlendirme & Öneri Kartları
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.show_chart,
                          color: AppColors.primaryGreen,
                          size: 24,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Genel Değerlendirme',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Bu hafta genel olarak iyi bir konfor seviyesi yakaladınız. En konforlu gününüz 18 Mayıs Cumartesi oldu.',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.primaryGreen,
                          size: 24,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Öneri',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Öğle saatlerinde UV ışınları arttığı için güneş koruyucu kullanmanız önerilir.',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textDark,
                                ),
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
      // Geçmiş sayfasındaki Scaffold'un kapanışına doğru eklenecek:
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Her tıklamada 40 ile 100 arasında rastgele 7 yeni sayı üretiyoruz
          final random = Random();
          final randomScores = List.generate(
            7,
            (_) => 40.0 + random.nextInt(61),
          );

          // Yeni ürettiğimiz listeyi Riverpod'a gönderiyoruz
          ref.read(weeklyScoresProvider.notifier).state = randomScores;
        },
        backgroundColor: AppColors.primaryGreen,
        child: const Icon(Icons.shuffle, color: Colors.white),
      ),
    ); // <-- Scaffold kapanışı
  }

  Widget _buildTabButton(String text, int index) {
    bool isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : AppColors.textGrey,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  // Artık dışarıdan dinamik bir liste (scores) alıyor
  Widget _buildAreaChart(List<double> scores) {
    // Aldığımız listeyi FlSpot (grafik noktası) formatına dönüştürüyoruz
    List<FlSpot> spots = [];
    for (int i = 0; i < scores.length; i++) {
      spots.add(FlSpot(i.toDouble(), scores[i]));
    }

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots, // Dinamik noktalarımızı buraya verdik
            isCurved: false,
            color: Colors.green.shade400,
            barWidth: 2,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: Colors.green.shade400.withOpacity(0.2),
            ),
          ),
        ],
      ),
      // FlChart'ın güzel bir animasyonla güncellenmesi için:
      duration: const Duration(milliseconds: 250),
    );
  }

  Widget _buildSummaryRow(
    String date,
    String score,
    String status,
    Color statusColor,
    String temp,
    String steps,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              date,
              style: const TextStyle(fontSize: 11, color: AppColors.textDark),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              score,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: statusColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              temp,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              steps,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, String percentage) {
    // Tüm satırı sığdırmak için FittedBox ile sarıyoruz
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: AppColors.textGrey),
          ),
          const SizedBox(
            width: 8,
          ), // Hata veren Spacer() yerine sabit SizedBox koyduk
          Text(
            percentage,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildUncomfortableTimeRow(String day, String time, String score) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.wb_sunny_outlined, color: Colors.redAccent, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                day,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                time,
                style: const TextStyle(fontSize: 9, color: AppColors.textGrey),
              ),
            ],
          ),
        ),
        Column(
          children: [
            const Text(
              'Skor',
              style: TextStyle(fontSize: 8, color: AppColors.textGrey),
            ),
            Text(
              score,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.redAccent,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

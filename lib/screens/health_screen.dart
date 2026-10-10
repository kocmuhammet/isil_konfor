import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; // Grafikler için paketimiz
import '../utils/constants.dart';

class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  // Aktif olan sekmeyi tutmak için (0: Gün, 1: Hafta, 2: Ay)
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundWhite,
      appBar: AppBar(
        backgroundColor: AppColors.backgroundWhite,
        elevation: 0,
        title: const Text(
          'Sağlık Verileri',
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
              Icons.calendar_today_outlined,
              color: AppColors.textDark,
            ),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Üst Sekmeler (Gün - Hafta - Ay)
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

            // Kalp Atış Hızı Kartı (Çizgi Grafik)
            _buildChartCard(
              title: 'Kalp Atış Hızı',
              value: '72',
              unit: 'bpm',
              icon: Icons.favorite,
              iconColor: Colors.redAccent,
              chart: _buildLineChart(Colors.redAccent, false),
            ),
            const SizedBox(height: 16),

            // HRV Kartı (Noktalı Çizgi Grafik)
            _buildChartCard(
              title: 'Kalp Atış Değişkenliği (HRV)',
              value: '45',
              unit: 'ms',
              icon: Icons.monitor_heart,
              iconColor: Colors.green,
              chart: _buildLineChart(Colors.green, true),
            ),
            const SizedBox(height: 16),

            // Vücut Sıcaklığı (Alan Grafik)
            _buildChartCard(
              title: 'Vücut Sıcaklığı',
              value: '36.5',
              unit: '°C',
              icon: Icons.device_thermostat,
              iconColor: Colors.blueAccent,
              chart: _buildAreaChart(Colors.blueAccent),
            ),
            const SizedBox(height: 16),

            // Aktivite Seviyesi (Bar Grafik)
            _buildChartCard(
              title: 'Aktivite Seviyesi',
              value: '5.210',
              unit: 'adım',
              icon: Icons.directions_run,
              iconColor: Colors.purpleAccent,
              chart: _buildBarChart(Colors.purpleAccent),
            ),
            const SizedBox(height: 24),

            // Alt Özet Kartları
            Row(
              children: [
                _buildSummaryCard(
                  'Adım',
                  '5.210',
                  'adım',
                  Icons.directions_walk,
                  Colors.green,
                ),
                const SizedBox(width: 8),
                _buildSummaryCard(
                  'Kalori',
                  '320',
                  'kcal',
                  Icons.local_fire_department,
                  Colors.orange,
                ),
                const SizedBox(width: 8),
                _buildSummaryCard(
                  'Aktif Süre',
                  '48',
                  'dk',
                  Icons.schedule,
                  Colors.blue,
                ),
                const SizedBox(width: 8),
                _buildSummaryCard(
                  'Uyku Süresi',
                  '7.2',
                  'saat',
                  Icons.bed,
                  Colors.purple,
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Özel Sekme Butonu
  Widget _buildTabButton(String text, int index) {
    bool isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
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

  // Genel Grafik Kartı İskeleti
  Widget _buildChartCard({
    required String title,
    required String value,
    required String unit,
    required IconData icon,
    required Color iconColor,
    required Widget chart,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.05),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: iconColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const Text(
                'Ortalama',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: const TextStyle(fontSize: 14, color: AppColors.textGrey),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Grafik Alanı
          SizedBox(height: 80, child: chart),
          const SizedBox(height: 8),
          // X Ekseni saatleri (Göstermelik)
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '00:00',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
              Text(
                '06:00',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
              Text(
                '12:00',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
              Text(
                '18:00',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
              Text(
                '24:00',
                style: TextStyle(fontSize: 10, color: AppColors.textGrey),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // En alttaki küçük özet kartları
  Widget _buildSummaryCard(
    String title,
    String value,
    String unit,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(
              title,
              style: const TextStyle(fontSize: 10, color: AppColors.textDark),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            Text(
              unit,
              style: const TextStyle(fontSize: 10, color: AppColors.textGrey),
            ),
          ],
        ),
      ),
    );
  }

  // --- GRAFİK YARDIMCI WIDGET'LARI (fl_chart kullanarak) ---

  Widget _buildLineChart(Color color, bool showDots) {
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            // Örnek veriler (İleride API'den gelecek)
            spots: const [
              FlSpot(0, 3),
              FlSpot(1, 4),
              FlSpot(2, 2.5),
              FlSpot(3, 4.5),
              FlSpot(4, 3),
              FlSpot(5, 5),
              FlSpot(6, 4),
              FlSpot(7, 6),
            ],
            isCurved: true,
            color: color,
            barWidth: 2,
            dotData: FlDotData(show: showDots), // Noktaları göster/gizle
          ),
        ],
      ),
    );
  }

  Widget _buildAreaChart(Color color) {
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: const [
              FlSpot(0, 36.5),
              FlSpot(1, 36.6),
              FlSpot(2, 36.4),
              FlSpot(3, 36.7),
              FlSpot(4, 36.5),
              FlSpot(5, 36.8),
              FlSpot(6, 36.6),
              FlSpot(7, 36.5),
            ],
            isCurved: true,
            color: color,
            barWidth: 2,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: color.withOpacity(0.2), // Grafiğin altını doldurur
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(Color color) {
    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: [
          _makeBarData(0, 5, color),
          _makeBarData(1, 7, color),
          _makeBarData(2, 4, color),
          _makeBarData(3, 8, color),
          _makeBarData(4, 3, color),
          _makeBarData(5, 6, color),
          _makeBarData(6, 9, color),
          _makeBarData(7, 5, color),
        ],
      ),
    );
  }

  BarChartGroupData _makeBarData(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: color.withOpacity(0.6),
          width: 12,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/history_models.dart';
import '../providers/history_provider.dart';
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/tr_date.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class HealthScreen extends ConsumerWidget {
  const HealthScreen({super.key});

  Future<void> _pickDate(BuildContext context, WidgetRef ref, PeriodSel sel) async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: sel.anchor,
      firstDate: addDays(today, -365),
      lastDate: today,
    );
    if (picked != null) ref.read(healthPeriodProvider.notifier).setAnchor(picked);
  }

  double _avg(List<FlSpot> s) =>
      s.isEmpty ? 0 : s.map((e) => e.y).reduce((a, b) => a + b) / s.length;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    ref.watch(historyVersionProvider);
    final sel = ref.watch(healthPeriodProvider);
    final demo = ref.watch(demoDataProvider);
    final store = ref.watch(historyStoreProvider);
    final notifier = ref.read(healthPeriodProvider.notifier);

    final isDay = sel.period == Period.day;
    final count = isDay ? 24 : sel.period.days;
    final maxX = (count - 1).toDouble();

    final hr = <FlSpot>[];
    final hrv = <FlSpot>[];
    final temp = <FlSpot>[];
    final stepVals = List<double>.filled(count, 0);

    int stepsMetric = 0;
    double sleepMetric = 0;

    if (isDay) {
      final hours = store.hourly(sel.anchor, demo: demo);
      for (var i = 0; i < 24; i++) {
        final h = hours[i];
        if (h == null) continue;
        hr.add(FlSpot(i.toDouble(), h.hr));
        hrv.add(FlSpot(i.toDouble(), h.hrv));
        temp.add(FlSpot(i.toDouble(), h.temp));
        stepVals[i] = h.steps.toDouble();
      }
      final d = store.dayStat(sel.anchor, demo: demo);
      stepsMetric = d.steps;
      sleepMetric = d.sleep;
    } else {
      final days = store.days(sel.anchor, count, demo: demo);
      final withData = <DayStat>[];
      for (var i = 0; i < days.length; i++) {
        final d = days[i];
        if (!d.hasData) continue;
        withData.add(d);
        hr.add(FlSpot(i.toDouble(), d.hr));
        hrv.add(FlSpot(i.toDouble(), d.hrv));
        temp.add(FlSpot(i.toDouble(), d.temp));
        stepVals[i] = d.steps.toDouble();
      }
      if (withData.isNotEmpty) {
        stepsMetric = (withData.fold<int>(0, (s, e) => s + e.steps) / withData.length).round();
        sleepMetric = withData.fold<double>(0, (s, e) => s + e.sleep) / withData.length;
      }
    }

    String xLabel(int i) {
      if (isDay) return hourLabel(i);
      final d = addDays(sel.start, i);
      if (sel.period == Period.week) return trDaysShort[d.weekday - 1];
      return '${d.day}';
    }

    final interval = isDay ? 6.0 : (sel.period == Period.week ? 1.0 : 5.0);
    final barWidth = isDay ? 7.0 : (sel.period == Period.week ? 16.0 : 5.0);
    final kcal = (stepsMetric * 0.04).round();
    final activeMin = (stepsMetric / 100).round();

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Sağlık Verileri',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Tarih seç',
            icon: Icon(Icons.calendar_today_outlined, color: p.textPrimary),
            onPressed: () => _pickDate(context, ref, sel),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: context.pagePadding, vertical: 12),
          children: [
            PeriodTabs(value: sel.period, onChanged: notifier.setPeriod),
            const SizedBox(height: 16),
            PeriodHeader(
              sel: sel,
              onPrev: () => notifier.shift(-1),
              onNext: () => notifier.shift(1),
              onPickDate: () => _pickDate(context, ref, sel),
            ),
            const SizedBox(height: 12),
            const InfoNote(
              icon: Icons.science_outlined,
              text:
                  'Akıllı saat verileri (nabız, HRV, vücut ısısı, uyku) şimdilik simülasyondur. '
                  'Adım verisi telefonunuzun sensöründen gelir.',
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Kalp Atış Hızı',
              icon: Icons.favorite,
              color: Colors.redAccent,
              value: hr.isEmpty ? '--' : '${_avg(hr).round()}',
              unit: 'bpm',
              chart: TrendLineChart(
                spots: hr, color: Colors.redAccent, maxX: maxX, interval: interval, xLabel: xLabel,
              ),
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Kalp Atış Değişkenliği (HRV)',
              icon: Icons.monitor_heart,
              color: Colors.green,
              value: hrv.isEmpty ? '--' : '${_avg(hrv).round()}',
              unit: 'ms',
              chart: TrendLineChart(
                spots: hrv, color: Colors.green, maxX: maxX, interval: interval, xLabel: xLabel, dots: true,
              ),
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Vücut Sıcaklığı',
              icon: Icons.device_thermostat,
              color: Colors.blueAccent,
              value: temp.isEmpty ? '--' : _avg(temp).toStringAsFixed(1),
              unit: '°C',
              chart: TrendLineChart(
                spots: temp, color: Colors.blueAccent, maxX: maxX, interval: interval, xLabel: xLabel,
                dots: true, filled: true,
              ),
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Aktivite Seviyesi',
              icon: Icons.directions_run,
              color: Colors.purpleAccent,
              value: formatInt(stepsMetric),
              unit: isDay ? 'adım' : 'adım / gün',
              chart: TrendBarChart(
                values: stepVals, color: Colors.purpleAccent, interval: interval,
                xLabel: xLabel, barWidth: barWidth,
              ),
            ),
            const SizedBox(height: 16),
            AdaptiveGrid(
              minItemWidth: 120,
              maxColumns: 4,
              children: [
                _SummaryTile(Icons.directions_walk, Colors.green, isDay ? 'Adım' : 'Adım (ort.)', formatInt(stepsMetric), 'adım'),
                _SummaryTile(Icons.local_fire_department, Colors.orange, 'Kalori (tahmini)', '$kcal', 'kcal'),
                _SummaryTile(Icons.schedule, Colors.blue, 'Aktif Süre', '$activeMin', 'dk'),
                _SummaryTile(Icons.bed, Colors.purple, 'Uyku (sim.)', sleepMetric.toStringAsFixed(1), 'saat'),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final String value;
  final String unit;
  final Widget chart;

  const _MetricCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.value,
    required this.unit,
    required this.chart,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text('Ortalama', style: TextStyle(fontSize: 11, color: p.textSecondary)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: p.textPrimary),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  unit,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: p.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          chart,
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String unit;

  const _SummaryTile(this.icon, this.color, this.title, this.value, this.unit);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.30)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: p.textPrimary),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: p.textPrimary),
            ),
          ),
          Text(unit, style: TextStyle(fontSize: 11, color: p.textSecondary)),
        ],
      ),
    );
  }
}

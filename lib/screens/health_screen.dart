import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../models/history_models.dart';
import '../providers/health_provider.dart';
import '../providers/history_provider.dart' hide Period, PeriodSel;
import '../providers/settings_provider.dart';
import '../providers/steps_provider.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/tr_date.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  final Health _health = Health();
  String? _loadedKey;
  int _refreshNonce = 0;
  int _hcTotalSteps = 0;
  List<double> _hcBuckets = const [];

  Future<void> _pickDate(BuildContext context, PeriodSel sel) async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: sel.anchor,
      firstDate: addDays(today, -365),
      lastDate: today,
    );
    if (picked != null) {
      ref.read(healthPeriodProvider.notifier).setAnchor(picked);
    }
  }

  double _avg(List<FlSpot> s) =>
      s.isEmpty ? 0 : s.map((e) => e.y).reduce((a, b) => a + b) / s.length;

  void _ensureHcLoaded(PeriodSel sel) {
    final isDay = sel.period == Period.day;
    final count = isDay ? 24 : sel.period.days;
    final rangeStart = isDay ? dateOnly(sel.anchor) : dateOnly(sel.start);
    final key = '${sel.period.name}_${rangeStart.toIso8601String()}_$_refreshNonce';

    if (_loadedKey == key) return;
    _loadedKey = key;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadHcSteps(
          key: key,
          rangeStart: rangeStart,
          count: count,
          isDay: isDay,
        );
      }
    });
  }

  Future<void> _loadHcSteps({
    required String key,
    required DateTime rangeStart,
    required int count,
    required bool isDay,
  }) async {
    final buckets = List<double>.filled(count, 0);
    try {
      await _health.configure();
      final hasPerm =
          await _health.hasPermissions([HealthDataType.STEPS]) ?? false;
      if (!hasPerm || !mounted || _loadedKey != key) return;

      final now = DateTime.now();
      final rangeEnd = isDay
          ? DateTime(rangeStart.year, rangeStart.month, rangeStart.day, 23, 59, 59)
          : addDays(rangeStart, count);
      final effectiveEnd = rangeEnd.isAfter(now) ? now : rangeEnd;

      if (!effectiveEnd.isAfter(rangeStart)) {
        if (mounted && _loadedKey == key) {
          setState(() {
            _hcTotalSteps = 0;
            _hcBuckets = buckets;
          });
        }
        return;
      }

      final total =
          await _health.getTotalStepsInInterval(rangeStart, effectiveEnd) ?? 0;
      final points = await _health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: rangeStart,
        endTime: effectiveEnd,
      );

      if (!mounted || _loadedKey != key) return;

      for (final pt in points) {
        if (pt.value is! NumericHealthValue) continue;
        final val = (pt.value as NumericHealthValue).numericValue.toDouble();
        if (val <= 0) continue;

        if (isDay) {
          if (dateOnly(pt.dateFrom) == rangeStart) {
            final h = pt.dateFrom.hour.clamp(0, 23);
            buckets[h] += val;
          }
        } else {
          final dayIndex =
              dateOnly(pt.dateFrom).difference(rangeStart).inDays;
          if (dayIndex >= 0 && dayIndex < count) {
            buckets[dayIndex] += val;
          }
        }
      }

      // Birden fazla kaynak (telefon + saat) varsa çubukları tekilleştirilmiş toplama oranla
      final rawSum = buckets.fold<double>(0, (a, b) => a + b);
      if (total > 0 && rawSum > 0) {
        final ratio = total / rawSum;
        for (var i = 0; i < buckets.length; i++) {
          buckets[i] = (buckets[i] * ratio).roundToDouble();
        }
      }

      setState(() {
        _hcTotalSteps = total;
        _hcBuckets = buckets;
      });
    } catch (_) {
      // Health Connect erişilemezse yerel HistoryStore verileri gösterilmeye devam eder.
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    ref.watch(historyVersionProvider);
    final sel = ref.watch(healthPeriodProvider);
    final demo = ref.watch(demoDataProvider);
    final store = ref.watch(historyStoreProvider);
    final bio = ref.watch(biometricsProvider);
    final liveSteps = ref.watch(stepsProvider).steps;
    final notifier = ref.read(healthPeriodProvider.notifier);

    _ensureHcLoaded(sel);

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
        if (h != null) {
          hr.add(FlSpot(i.toDouble(), h.hr));
          hrv.add(FlSpot(i.toDouble(), h.hrv));
          temp.add(FlSpot(i.toDouble(), h.temp));
          stepVals[i] = h.steps.toDouble();
        }
        if (_hcBuckets.length == 24 && _hcBuckets[i] > stepVals[i]) {
          stepVals[i] = _hcBuckets[i];
        }
      }

      final d = store.dayStat(sel.anchor, demo: demo);
      final bucketSum = stepVals.fold<double>(0, (a, b) => a + b).round();
      stepsMetric = math.max(d.steps, math.max(_hcTotalSteps, bucketSum));
      sleepMetric = d.sleep;

      final today = dateOnly(DateTime.now());
      if (dateOnly(sel.anchor) == today && liveSteps > stepsMetric) {
        final diff = liveSteps - stepsMetric;
        stepsMetric = liveSteps;
        final currentHour = DateTime.now().hour.clamp(0, 23);
        stepVals[currentHour] += diff.toDouble();
      }
    } else {
      final days = store.days(sel.anchor, count, demo: demo);
      final withData = <DayStat>[];
      for (var i = 0; i < days.length; i++) {
        final d = days[i];
        final hcDaySteps =
            (_hcBuckets.length == count) ? _hcBuckets[i] : 0.0;
        if (!d.hasData && hcDaySteps <= 0) continue;

        if (d.hasData) {
          withData.add(d);
          hr.add(FlSpot(i.toDouble(), d.hr));
          hrv.add(FlSpot(i.toDouble(), d.hrv));
          temp.add(FlSpot(i.toDouble(), d.temp));
        }
        stepVals[i] = math.max(d.steps.toDouble(), hcDaySteps);
      }

      final activeDays = stepVals.where((v) => v > 0).length;
      if (activeDays > 0) {
        final totalPeriodSteps = stepVals.fold<double>(0, (a, b) => a + b);
        stepsMetric = (totalPeriodSteps / activeDays).round();
      }
      if (withData.isNotEmpty) {
        sleepMetric =
            withData.fold<double>(0, (s, e) => s + e.sleep) / withData.length;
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
    final kcal = (bio.activeCalories != null && bio.activeCalories! > 0)
        ? bio.activeCalories!.round()
        : (stepsMetric * 0.04).round();
    final activeMin = (stepsMetric / 100).round();

    final infoText = bio.simulated
        ? 'Saat verisi aktif değil (${bio.sourceLabel}). Adım verisi telefon sensöründen; '
            'diğer metrikler yedek/simülasyon modundan sağlanıyor.'
        : 'Canlı biyometrik veriler ${bio.sourceLabel} üzerinden okunuyor (Anlık nabız: ${bio.heartRate} bpm).';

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
            tooltip: 'Sağlık verilerini yenile',
            icon: Icon(Icons.sync, color: p.textPrimary),
            onPressed: () async {
              await ref.read(stepsProvider.notifier).syncWithHealthConnect();
              await ref.read(biometricsProvider.notifier).refreshNow();
              if (!mounted) return;
              setState(() => _refreshNonce++);
            },
          ),
          IconButton(
            tooltip: 'Tarih seç',
            icon: Icon(Icons.calendar_today_outlined, color: p.textPrimary),
            onPressed: () => _pickDate(context, sel),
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
              onPickDate: () => _pickDate(context, sel),
            ),
            const SizedBox(height: 12),
            InfoNote(
              icon: bio.simulated ? Icons.watch_off_outlined : Icons.watch_outlined,
              text: infoText,
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Kalp Atış Hızı',
              icon: Icons.favorite,
              color: Colors.redAccent,
              value: !bio.simulated
                  ? '${bio.heartRate}'
                  : (hr.isEmpty ? '${bio.heartRate}' : '${_avg(hr).round()}'),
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
              value: !bio.simulated
                  ? '${bio.hrv}'
                  : (hrv.isEmpty ? '${bio.hrv}' : '${_avg(hrv).round()}'),
              unit: 'ms',
              chart: TrendLineChart(
                spots: hrv, color: Colors.green, maxX: maxX, interval: interval, xLabel: xLabel, dots: true,
              ),
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Vücut Sıcaklığı',
              subtitle: 'Tahmini',
              icon: Icons.device_thermostat,
              color: Colors.blueAccent,
              value: !bio.simulated
                  ? bio.bodyTemp.toStringAsFixed(1)
                  : (temp.isEmpty ? bio.bodyTemp.toStringAsFixed(1) : _avg(temp).toStringAsFixed(1)),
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
                _SummaryTile(
                  Icons.local_fire_department,
                  Colors.orange,
                  bio.activeCalories != null ? 'Kalori (HC)' : 'Kalori (tahmini)',
                  '$kcal',
                  'kcal',
                ),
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
  final String? subtitle;
  final IconData icon;
  final Color color;
  final String value;
  final String unit;
  final Widget chart;

  const _MetricCard({
    required this.title,
    this.subtitle,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ],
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
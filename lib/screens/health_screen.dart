import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/history_models.dart';
import '../providers/health_provider.dart';
import '../providers/history_provider.dart' hide Period, PeriodSel;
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

class _HealthScreenState extends ConsumerState<HealthScreen> with WidgetsBindingObserver {
  String? _loadedKey;
  int _refreshNonce = 0;
  DateTime _lastObservedDay = dateOnly(DateTime.now());
  WatchPeriodHistory? _periodHistory;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final today = dateOnly(DateTime.now());
      if (today != _lastObservedDay) {
        _lastObservedDay = today;
        ref.read(healthPeriodProvider.notifier).setAnchor(today);
      }
      ref.read(biometricsProvider.notifier).refreshNow();
      ref.read(historyRecorderProvider).syncFromHealthConnect();
      setState(() => _refreshNonce++);
    }
  }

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
      await ref.read(historyRecorderProvider).syncFromHealthConnect(specificDay: picked);
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    _loadedKey = null;
    _periodHistory = null;
  }

  double _avg(List<FlSpot> s) =>
      s.isEmpty ? 0 : s.map((e) => e.y).reduce((a, b) => a + b) / s.length;

  void _ensurePeriodLoaded(PeriodSel sel, bool connected, DateTime updatedAt) {
    final isDay = sel.period == Period.day;
    final count = isDay ? 24 : sel.period.days;
    final rangeStart = isDay ? dateOnly(sel.anchor) : dateOnly(sel.start);
    final updateBucket = updatedAt.millisecondsSinceEpoch ~/ 60000;
    final key =
        '${connected}_${sel.period.name}_${rangeStart.toIso8601String()}_${_refreshNonce}_$updateBucket';

    if (_loadedKey == key) return;
    _loadedKey = key;

    if (!connected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _periodHistory = WatchPeriodHistory.empty(count, connected: false));
        }
      });
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final source = ref.read(watchSourceProvider);
      final data = await source.fetchPeriodHistory(
        rangeStart: rangeStart,
        count: count,
        isDay: isDay,
      );
      if (mounted && _loadedKey == key) {
        setState(() => _periodHistory = data);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    ref.watch(historyRecorderProvider);
    ref.watch(historyVersionProvider);
    final sel = ref.watch(healthPeriodProvider);
    final store = ref.watch(historyStoreProvider);
    final bio = ref.watch(biometricsProvider);
    final notifier = ref.read(healthPeriodProvider.notifier);

    final today = dateOnly(DateTime.now());
    if (today != _lastObservedDay) {
      final prevDay = _lastObservedDay;
      _lastObservedDay = today;
      if (dateOnly(sel.anchor) == prevDay) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) notifier.setAnchor(today);
        });
      }
    }

    _ensurePeriodLoaded(sel, bio.connected, bio.updatedAt);

    final isDay = sel.period == Period.day;
    final isWeek = sel.period == Period.week;
    final count = isDay ? 24 : sel.period.days;
    final maxX = (count - 1).toDouble();

    final hr = <FlSpot>[];
    final temp = <FlSpot>[];
    final stepVals = List<double>.filled(count, 0);

    int stepsMetric = 0;
    int caloriesMetric = 0;
    int activeMinutesMetric = 0;
    double sleepMetric = 0.0;

    if (bio.connected) {
      final hc = _periodHistory;
      if (isDay) {
        final hours = store.hourly(sel.anchor);
        final isToday = dateOnly(sel.anchor) == today;
        final currentHour = DateTime.now().hour;

        for (var i = 0; i < 24; i++) {
          final h = hours[i];
          final hcHr = (hc != null && hc.hrBuckets.length == 24) ? hc.hrBuckets[i] : 0.0;
          final hcTemp = (hc != null && hc.tempBuckets.length == 24) ? hc.tempBuckets[i] : 0.0;
          final hcStep = (hc != null && hc.stepBuckets.length == 24) ? hc.stepBuckets[i] : 0.0;

          var valHr = hcHr > 0 ? hcHr : (h?.hr ?? 0);
          var valTemp = hcTemp > 0 ? hcTemp : (h?.temp ?? 0);

          if (isToday && i == currentHour && valHr <= 0 && bio.heartRate > 0) {
            valHr = bio.heartRate.toDouble();
            if (valTemp <= 0 && bio.bodyTemp > 0) {
              valTemp = bio.bodyTemp;
            }
          }

          if (valHr > 0) hr.add(FlSpot(i.toDouble(), valHr));
          if (valTemp > 0) temp.add(FlSpot(i.toDouble(), valTemp));
          stepVals[i] = hcStep > 0 ? hcStep : (h?.steps ?? 0).toDouble();
        }

        final d = store.dayStat(sel.anchor);
        final bucketSteps = stepVals.fold<double>(0, (a, b) => a + b).round();
        final hcTotalSteps =
            (hc != null && hc.totalSteps > 0) ? hc.totalSteps : bucketSteps;

        stepsMetric = hcTotalSteps > 0
            ? hcTotalSteps
            : (isToday && bio.steps > 0 ? bio.steps : d.steps);

        caloriesMetric = (hc != null && hc.totalCalories > 0)
            ? hc.totalCalories.round()
            : (isToday && bio.activeCalories > 0
                ? bio.activeCalories.round()
                : d.calories.round());

        activeMinutesMetric = (hc != null && hc.totalActiveMinutes > 0)
            ? hc.totalActiveMinutes
            : (isToday && bio.activeMinutes > 0 ? bio.activeMinutes : d.activeMinutes);

        sleepMetric = (hc != null && hc.avgSleepHours > 0)
            ? hc.avgSleepHours
            : (isToday && bio.sleepHours > 0 ? bio.sleepHours : d.sleep);
      } else {
        final days = store.days(sel.anchor, count);
        final calList = <double>[];
        final actList = <double>[];
        final slpList = <double>[];

        for (var i = 0; i < days.length; i++) {
          final d = days[i];
          final hcHr = (hc != null && hc.hrBuckets.length == count) ? hc.hrBuckets[i] : 0.0;
          final hcTemp = (hc != null && hc.tempBuckets.length == count) ? hc.tempBuckets[i] : 0.0;
          final hcStep = (hc != null && hc.stepBuckets.length == count) ? hc.stepBuckets[i] : 0.0;
          final hcCal =
              (hc != null && hc.calorieBuckets.length == count) ? hc.calorieBuckets[i] : 0.0;
          final hcAct = (hc != null && hc.activeMinuteBuckets.length == count)
              ? hc.activeMinuteBuckets[i]
              : 0.0;
          final hcSlp =
              (hc != null && hc.sleepBuckets.length == count) ? hc.sleepBuckets[i] : 0.0;

          final valHr = hcHr > 0 ? hcHr : d.hr;
          final valTemp = hcTemp > 0 ? hcTemp : d.temp;
          final valSteps = hcStep > 0 ? hcStep : d.steps.toDouble();
          final valCal = hcCal > 0 ? hcCal : d.calories;
          final valAct = hcAct > 0 ? hcAct : d.activeMinutes.toDouble();
          final valSlp = hcSlp > 0 ? hcSlp : d.sleep;

          if (valHr > 0) hr.add(FlSpot(i.toDouble(), valHr));
          if (valTemp > 0) temp.add(FlSpot(i.toDouble(), valTemp));
          stepVals[i] = valSteps;
          if (valCal > 0) calList.add(valCal);
          if (valAct > 0) actList.add(valAct);
          if (valSlp > 0) slpList.add(valSlp);
        }

        final activeDays = stepVals.where((v) => v > 0).length;
        if (activeDays > 0) {
          stepsMetric = (stepVals.fold<double>(0, (a, b) => a + b) / activeDays).round();
        }
        if (calList.isNotEmpty) {
          caloriesMetric = (calList.reduce((a, b) => a + b) / calList.length).round();
        }
        if (actList.isNotEmpty) {
          activeMinutesMetric = (actList.reduce((a, b) => a + b) / actList.length).round();
        }
        if (slpList.isNotEmpty) {
          sleepMetric = slpList.reduce((a, b) => a + b) / slpList.length;
        }
      }
    }

    String xLabel(int i) {
      if (isDay) return hourLabel(i);
      final d = addDays(sel.start, i);
      if (isWeek) return trDaysShort[d.weekday - 1];
      return '${d.day}';
    }

    final interval = isDay ? 6.0 : (isWeek ? 1.0 : 5.0);
    final barWidth = isDay ? 7.0 : (isWeek ? 16.0 : 5.0);

    final avgBadge = isDay
        ? 'Günlük Ort.'
        : (isWeek ? 'Haftalık Ort.' : 'Aylık Ort.');
    final activityBadge = isDay
        ? 'Günlük Toplam'
        : (isWeek ? 'Haftalık Ort.' : 'Aylık Ort.');

    final hrDisplay = !bio.connected
        ? '0'
        : (hr.isNotEmpty ? '${_avg(hr).round()}' : '${bio.heartRate}');
    final tempDisplay = !bio.connected
        ? '0.0'
        : (temp.isNotEmpty
            ? _avg(temp).toStringAsFixed(1)
            : bio.bodyTemp.toStringAsFixed(1));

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
            icon: Icon(Icons.sync_rounded, color: p.textPrimary),
            onPressed: () async {
              await ref.read(biometricsProvider.notifier).refreshNow();
              if (ref.read(biometricsProvider).connected) {
                await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                await ref
                    .read(historyRecorderProvider)
                    .syncFromHealthConnect(specificDay: sel.anchor);
              }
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
            const SizedBox(height: 14),
            if (!bio.connected)
              AppCard(
                color: p.primarySoft,
                borderColor: p.primary.withValues(alpha: 0.30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: p.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.watch_off_rounded, color: p.primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Akıllı Saat Bağlı Değil',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Simülasyon verisi kapalıdır. Uyku, kalori, adım, nabız ve aktif süre verilerinin geçmişiyle birlikte çekilmesi için akıllı saatinizi bağlayın.',
                      style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final ok =
                              await ref.read(biometricsProvider.notifier).connectWatch();
                          if (ok) {
                            await ref.read(stepsProvider.notifier).syncWithHealthConnect();
                            await ref.read(historyRecorderProvider).syncFromHealthConnect();
                          }
                          if (!mounted) return;
                          setState(() => _refreshNonce++);
                        },
                        icon: const Icon(Icons.watch_rounded),
                        label: const Text('Akıllı Saat Bağla'),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              InfoNote(
                icon: Icons.watch_rounded,
                text:
                    'Tüm veriler ${bio.sourceLabel} üzerinden geçmişiyle birlikte çekiliyor. Vücut sıcaklığı saat verilerinden tahmini hesaplanır.',
              ),
              if (bio.diagnosticNote.isNotEmpty) ...[
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.10),
                  borderColor: const Color(0xFFF59E0B).withValues(alpha: 0.30),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          bio.diagnosticNote,
                          style: TextStyle(fontSize: 11.5, color: p.textPrimary, height: 1.35),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await ref.read(biometricsProvider.notifier).connectWatch();
                          await ref.read(historyRecorderProvider).syncFromHealthConnect();
                          if (mounted) setState(() => _refreshNonce++);
                        },
                        child: const Text('İzinler', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),

            // 2x2 Dönem Özeti Kartları
            AdaptiveGrid(
              minItemWidth: 145,
              maxColumns: 2,
              spacing: 10,
              children: [
                _SummaryTile(
                  Icons.directions_walk_rounded,
                  const Color(0xFFF97316),
                  isDay
                      ? 'Günlük Adım'
                      : (isWeek ? 'Haftalık Ort. Adım' : 'Aylık Ort. Adım'),
                  formatInt(stepsMetric),
                  isDay ? 'adım' : 'adım / gün',
                ),
                _SummaryTile(
                  Icons.local_fire_department_rounded,
                  const Color(0xFFEA580C),
                  isDay
                      ? 'Günlük Kalori'
                      : (isWeek ? 'Haftalık Ort. Kalori' : 'Aylık Ort. Kalori'),
                  '$caloriesMetric',
                  isDay ? 'kcal' : 'kcal / gün',
                ),
                _SummaryTile(
                  Icons.timer_rounded,
                  const Color(0xFF0D9488),
                  isDay
                      ? 'Aktif Süre'
                      : (isWeek ? 'Haftalık Ort. Aktif' : 'Aylık Ort. Aktif'),
                  '$activeMinutesMetric',
                  isDay ? 'dk' : 'dk / gün',
                ),
                _SummaryTile(
                  Icons.bedtime_rounded,
                  const Color(0xFF6366F1),
                  isDay
                      ? 'Uyku'
                      : (isWeek ? 'Haftalık Ort. Uyku' : 'Aylık Ort. Uyku'),
                  sleepMetric.toStringAsFixed(1),
                  isDay ? 'saat' : 'saat / gün',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Trend Grafikleri
            _MetricCard(
              title: 'Kalp Atış Hızı',
              badge: avgBadge,
              icon: Icons.favorite_rounded,
              color: const Color(0xFFEF4444),
              value: hrDisplay,
              unit: 'bpm',
              chart: TrendLineChart(
                spots: hr,
                color: const Color(0xFFEF4444),
                maxX: maxX,
                interval: interval,
                xLabel: xLabel,
              ),
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Vücut Sıcaklığı',
              subtitle: 'Tahmini (Saat Verisinden)',
              badge: avgBadge,
              icon: Icons.device_thermostat_rounded,
              color: const Color(0xFF3B82F6),
              value: tempDisplay,
              unit: '°C',
              chart: TrendLineChart(
                spots: temp,
                color: const Color(0xFF3B82F6),
                maxX: maxX,
                interval: interval,
                xLabel: xLabel,
                dots: true,
                filled: true,
              ),
            ),
            const SizedBox(height: 16),
            _MetricCard(
              title: 'Aktivite Seviyesi',
              badge: activityBadge,
              icon: Icons.directions_run_rounded,
              color: const Color(0xFFF97316),
              value: formatInt(stepsMetric),
              unit: isDay ? 'adım' : 'adım / gün',
              chart: TrendBarChart(
                values: stepVals,
                color: const Color(0xFFF97316),
                interval: interval,
                xLabel: xLabel,
                barWidth: barWidth,
              ),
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
  final String badge;
  final IconData icon;
  final Color color;
  final String value;
  final String unit;
  final Widget chart;

  const _MetricCard({
    required this.title,
    this.subtitle,
    required this.badge,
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
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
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
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 10.5,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: p.background,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: p.border),
                ),
                child: Text(
                  badge,
                  style: TextStyle(fontSize: 11, color: p.textSecondary, fontWeight: FontWeight.w500),
                ),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        value,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        unit,
                        style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
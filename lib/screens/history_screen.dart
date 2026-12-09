import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/history_models.dart';
import '../providers/history_provider.dart' hide Period, PeriodSel;
import '../providers/settings_provider.dart';
import '../utils/app_theme.dart';
import '../utils/responsive.dart';
import '../utils/tr_date.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

const Color _good = Color(0xFF4CAF50);
const Color _mid = Color(0xFFFF9800);
const Color _bad = Color(0xFFF44336);

String _label(double s) => s >= 70 ? 'İyi' : (s >= 40 ? 'Orta' : 'Kötü');
Color _color(double s) => s >= 70 ? _good : (s >= 40 ? _mid : _bad);

double? _mean(Iterable<double> v) {
  final list = v.toList();
  if (list.isEmpty) return null;
  return list.reduce((a, b) => a + b) / list.length;
}

class _Row {
  final String label;
  final double? score;
  final double? temp;
  final int steps;
  const _Row(this.label, this.score, this.temp, this.steps);
}

class _Worst {
  final DateTime date;
  final int hour;
  final double score;
  const _Worst(this.date, this.hour, this.score);
}

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  Future<void> _pickDate(BuildContext context, WidgetRef ref, PeriodSel sel) async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: sel.anchor,
      firstDate: addDays(today, -365),
      lastDate: today,
    );
    if (picked != null) ref.read(historyPeriodProvider.notifier).setAnchor(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    ref.watch(historyVersionProvider);
    final sel = ref.watch(historyPeriodProvider);
    final demo = ref.watch(demoDataProvider);
    final store = ref.watch(historyStoreProvider);
    final notifier = ref.read(historyPeriodProvider.notifier);

    final isDay = sel.period == Period.day;
    final count = sel.period.days;

    Map<int, HourStat?> hoursMap = const {};
    List<DayStat> days = [];
    if (isDay) {
      hoursMap = store.hourly(sel.anchor, demo: demo);
    } else {
      days = store.days(sel.anchor, count, demo: demo);
    }

    // --- Grafik noktaları ve skorlar ---
    final spots = <FlSpot>[];
    final vals = <double>[];
    var anySim = false;
    if (isDay) {
      for (var i = 0; i < 24; i++) {
        final h = hoursMap[i];
        if (h == null) continue;
        if (h.simulated) anySim = true;
        final s = h.score;
        if (s != null) {
          spots.add(FlSpot(i.toDouble(), s));
          vals.add(s);
        }
      }
    } else {
      for (var i = 0; i < days.length; i++) {
        final d = days[i];
        if (!d.hasData) continue;
        if (d.simulated) anySim = true;
        final s = d.score;
        if (s != null) {
          spots.add(FlSpot(i.toDouble(), s));
          vals.add(s);
        }
      }
    }
    final avgScore = _mean(vals);

    // --- Önceki dönemle karşılaştırma ---
    final prevAnchor = addDays(sel.anchor, -sel.period.days);
    double? prevAvg;
    if (isDay) {
      prevAvg = _mean(
        store.hourly(prevAnchor, demo: demo).values.map((e) => e?.score).whereType<double>(),
      );
    } else {
      prevAvg = _mean(
        store.days(prevAnchor, count, demo: demo).map((e) => e.score).whereType<double>(),
      );
    }
    final diff = (avgScore != null && prevAvg != null) ? (avgScore - prevAvg).round() : null;
    final compareText = isDay
        ? 'Önceki güne göre'
        : (sel.period == Period.week ? 'Önceki haftaya göre' : 'Önceki aya göre');

    // --- Tablo satırları ---
    final rows = <_Row>[];
    if (isDay) {
      for (var b = 0; b < 6; b++) {
        final slice = [
          for (var h = b * 4; h < b * 4 + 4; h++)
            if (hoursMap[h] != null) hoursMap[h]!,
        ];
        final end = (b + 1) * 4;
        rows.add(_Row(
          '${hourLabel(b * 4)} – ${end == 24 ? '24:00' : hourLabel(end)}',
          _mean(slice.map((e) => e.score).whereType<double>()),
          _mean(slice.map((e) => e.temp)),
          slice.fold<int>(0, (s, e) => s + e.steps),
        ));
      }
    } else if (sel.period == Period.week) {
      for (final d in days) {
        if (!d.hasData) continue;
        rows.add(_Row(dayMonthWeekday(d.date), d.score, d.temp, d.steps));
      }
    } else {
      for (var i = 0; i < days.length; i += 7) {
        final chunk = days.sublist(i, i + 7 > days.length ? days.length : i + 7);
        final withData = chunk.where((e) => e.hasData).toList();
        rows.add(_Row(
          '${dayMonthShort(chunk.first.date)} – ${dayMonthShort(chunk.last.date)}',
          _mean(withData.map((e) => e.score).whereType<double>()),
          _mean(withData.map((e) => e.temp)),
          withData.fold<int>(0, (s, e) => s + e.steps),
        ));
      }
    }

    // --- Dağılım ---
    final good = vals.where((v) => v >= 70).length;
    final mid = vals.where((v) => v >= 40 && v < 70).length;
    final bad = vals.where((v) => v < 40).length;
    final total = vals.length;
    int pct(int n) => total == 0 ? 0 : (n * 100 / total).round();

    // --- En konforsuz zamanlar ---
    final worst = <_Worst>[];
    if (isDay) {
      for (var i = 0; i < 24; i++) {
        final s = hoursMap[i]?.score;
        if (s != null) worst.add(_Worst(sel.anchor, i, s));
      }
    } else {
      for (var i = 0; i < count; i++) {
        final date = addDays(sel.start, i);
        _Worst? low;
        final hs = store.hourly(date, demo: demo);
        for (var h = 0; h < 24; h++) {
          final s = hs[h]?.score;
          if (s != null && (low == null || s < low.score)) low = _Worst(date, h, s);
        }
        if (low != null) worst.add(low);
      }
    }
    worst.sort((a, b) => a.score.compareTo(b.score));
    final worst3 = worst.take(3).toList();

    // --- Metinler ---
    String evaluation() {
      if (avgScore == null) return 'Bu dönem için yeterli veri yok.';
      final lvl = avgScore >= 70 ? 'iyi' : (avgScore >= 40 ? 'orta' : 'zorlayıcı');
      var text = 'Bu dönemde genel olarak $lvl bir konfor seviyesi yakaladınız.';
      if (isDay) {
        HourStat? best;
        for (final h in hoursMap.values.whereType<HourStat>()) {
          final s = h.score;
          if (s != null && (best == null || s > (best.score ?? 0))) best = h;
        }
        if (best != null) text += ' En konforlu saatiniz ${hourLabel(best.hour)} civarı oldu.';
      } else {
        DayStat? best;
        for (final d in days) {
          final s = d.score;
          if (s != null && (best == null || s > (best.score ?? 0))) best = d;
        }
        if (best != null) text += ' En konforlu gününüz ${dayMonthWeekday(best.date)} oldu.';
      }
      return text;
    }

    String tip() {
      if (worst3.isEmpty) return 'Daha fazla veri biriktikçe kişisel öneriler burada görünecek.';
      final h = worst3.first.hour;
      if (h >= 11 && h <= 16) {
        return 'Öğle saatlerinde konforunuz düşüyor. Hafif ve nefes alan kıyafet, güneş koruyucu ve bol su önerilir.';
      }
      if (h < 9) {
        return 'Sabah saatlerinde konforunuz düşüyor. Katmanlı giyinmeniz ve ince bir ceket almanız önerilir.';
      }
      if (h >= 19) {
        return 'Akşam saatlerinde konforunuz düşüyor. Yanınıza bir hırka veya ceket almanız önerilir.';
      }
      return 'Konforunuzun en düşük olduğu saatlerde giyiminizi hava koşullarına göre ayarlayın.';
    }

    String xLabel(int i) {
      if (isDay) return hourLabel(i);
      final d = addDays(sel.start, i);
      if (sel.period == Period.week) return trDaysShort[d.weekday - 1];
      return '${d.day}';
    }

    final maxX = ((isDay ? 24 : count) - 1).toDouble();
    final interval = isDay ? 6.0 : (sel.period == Period.week ? 1.0 : 5.0);

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        title: Text(
          'Geçmiş Analizler',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.textPrimary),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Tarih seç',
            icon: Icon(Icons.calendar_month_outlined, color: p.textPrimary),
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
            if (anySim) ...[
              const SizedBox(height: 12),
              const InfoNote(
                icon: Icons.science_outlined,
                text:
                    'Bu aralığın kayıt bulunmayan kısımları örnek (simülasyon) veriyle gösteriliyor. '
                    'Uygulamayı kullandıkça gerçek kayıtlar bu verinin yerini alır.',
              ),
            ],
            const SizedBox(height: 16),

            // Ortalama skor
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ortalama Konfor Skoru',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            avgScore == null ? '--' : '${avgScore.round()}',
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: p.textPrimary,
                            ),
                          ),
                          Text('/100', style: TextStyle(fontSize: 16, color: p.textSecondary)),
                        ],
                      ),
                      if (avgScore != null)
                        Text(
                          _label(avgScore).toLowerCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _color(avgScore),
                          ),
                        ),
                    ],
                  ),
                  if (diff != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: (diff >= 0 ? _good : _bad).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${diff >= 0 ? '↑ +' : '↓ '}$diff  $compareText',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: diff >= 0 ? _good : _bad,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TrendLineChart(
                    spots: spots,
                    color: _good,
                    maxX: maxX,
                    interval: interval,
                    xLabel: xLabel,
                    dots: !isDay,
                    filled: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Özet tablosu
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isDay
                        ? 'Saatlere Göre Özet'
                        : (sel.period == Period.week ? 'Günlere Göre Özet' : 'Haftalara Göre Özet'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _tableRow(p, 'Tarih', 'Skor', 'Durum', 'Sıcaklık', 'Adım', header: true),
                  Divider(color: p.border, height: 12),
                  if (rows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text('Bu aralık için veri yok', style: TextStyle(color: p.textSecondary)),
                    ),
                  for (final r in rows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: _tableRow(
                        p,
                        r.label,
                        r.score == null ? '--' : '${r.score!.round()}/100',
                        r.score == null ? '--' : _label(r.score!),
                        r.temp == null ? '--' : '${r.temp!.toStringAsFixed(1)} °C',
                        formatInt(r.steps),
                        statusColor: r.score == null ? null : _color(r.score!),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Dağılım
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konfor Skoru Dağılımı',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            PieChart(
                              PieChartData(
                                sectionsSpace: 2,
                                centerSpaceRadius: 34,
                                sections: total == 0
                                    ? [
                                        PieChartSectionData(
                                          value: 1,
                                          color: p.border,
                                          radius: 16,
                                          showTitle: false,
                                        ),
                                      ]
                                    : [
                                        if (good > 0)
                                          PieChartSectionData(
                                            value: good.toDouble(),
                                            color: _good,
                                            radius: 16,
                                            showTitle: false,
                                          ),
                                        if (mid > 0)
                                          PieChartSectionData(
                                            value: mid.toDouble(),
                                            color: _mid,
                                            radius: 16,
                                            showTitle: false,
                                          ),
                                        if (bad > 0)
                                          PieChartSectionData(
                                            value: bad.toDouble(),
                                            color: _bad,
                                            radius: 16,
                                            showTitle: false,
                                          ),
                                      ],
                              ),
                            ),
                            Text(
                              total == 0 ? '--' : '${pct(good)}%',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: total == 0 ? p.textSecondary : _good,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          children: [
                            _legend(p, _good, 'İyi (70-100)', pct(good)),
                            const SizedBox(height: 10),
                            _legend(p, _mid, 'Orta (40-70)', pct(mid)),
                            const SizedBox(height: 10),
                            _legend(p, _bad, 'Kötü (0-40)', pct(bad)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // En konforsuz zamanlar
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'En Konforsuz Zamanlar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (worst3.isEmpty)
                    Text('Bu aralık için veri yok', style: TextStyle(color: p.textSecondary)),
                  for (var i = 0; i < worst3.length; i++) ...[
                    if (i > 0) Divider(color: p.border, height: 20),
                    Row(
                      children: [
                        const Icon(Icons.wb_sunny_outlined, color: _mid, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dayMonthWeekday(worst3[i].date),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                              Text(
                                '${hourLabel(worst3[i].hour)} - ${worst3[i].hour + 1 == 24 ? '24:00' : hourLabel(worst3[i].hour + 1)}',
                                style: TextStyle(fontSize: 12, color: p.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Skor', style: TextStyle(fontSize: 11, color: p.textSecondary)),
                            Text(
                              '${worst3[i].score.round()}',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: _color(worst3[i].score),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Genel değerlendirme ve öneri
            AppCard(
              color: p.primarySoft,
              borderColor: p.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.trending_up, color: p.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Genel Değerlendirme',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    evaluation(),
                    style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              color: p.primarySoft,
              borderColor: p.primarySoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lightbulb_outline, color: p.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Öneri',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: p.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tip(),
                    style: TextStyle(fontSize: 12.5, color: p.textPrimary, height: 1.45),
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

  Widget _tableRow(
    AppPalette p,
    String c1,
    String c2,
    String c3,
    String c4,
    String c5, {
    bool header = false,
    Color? statusColor,
  }) {
    final base = TextStyle(
      fontSize: header ? 11 : 12,
      color: header ? p.textSecondary : p.textPrimary,
    );
    Widget cell(String t, int flex, {TextStyle? style, TextAlign align = TextAlign.center}) => Expanded(
          flex: flex,
          child: Text(
            t,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: style ?? base,
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        cell(c1, 5, align: TextAlign.left),
        cell(c2, 3, style: header ? base : base.copyWith(fontWeight: FontWeight.bold)),
        cell(c3, 3, style: header ? base : base.copyWith(color: statusColor, fontWeight: FontWeight.w600)),
        cell(c4, 3),
        cell(c5, 3),
      ],
    );
  }

  Widget _legend(AppPalette p, Color color, String label, int percent) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '$percent%',
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: p.textPrimary),
        ),
      ],
    );
  }
}
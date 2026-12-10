import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

bool _shouldShowXLabel(int index, int count, double interval) {
  if (count <= 1) return index == 0;
  final step = interval.round().clamp(1, count);
  if (step <= 1) return true;
  final last = count - 1;
  if (index == 0 || index == last) return true;
  return index % step == 0 && (last - index) >= (step / 2).ceil();
}

class TrendLineChart extends StatelessWidget {
  final List<FlSpot> spots;
  final Color color;
  final double maxX;
  final double interval;
  final String Function(int) xLabel;
  final bool dots;
  final bool filled;
  final double height;

  const TrendLineChart({
    super.key,
    required this.spots,
    required this.color,
    required this.maxX,
    required this.interval,
    required this.xLabel,
    this.dots = false,
    this.filled = false,
    this.height = 160,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (spots.isEmpty) {
      return Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Text(
          'Bu dönem için ölçüm yok',
          style: TextStyle(fontSize: 12, color: p.textSecondary),
        ),
      );
    }

    final ys = spots.map((e) => e.y);
    final rawMin = ys.reduce(math.min);
    final rawMax = ys.reduce(math.max);
    final span = rawMax - rawMin;
    final pad = span < 0.5 ? 1.0 : span * 0.22;
    final minY = rawMin - pad;
    final maxY = rawMax + pad;
    final count = maxX.round() + 1;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX,
          minY: minY,
          maxY: maxY,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final idx = value.round();
                  if ((value - idx).abs() > 0.01 || idx < 0 || idx >= count) {
                    return const SizedBox.shrink();
                  }
                  if (!_shouldShowXLabel(idx, count, interval)) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 6,
                    child: Text(
                      xLabel(idx),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (touchedSpots) => touchedSpots
                  .map(
                    (s) => LineTooltipItem(
                      '${xLabel(s.x.round())}: ${s.y.toStringAsFixed(1)}',
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.25,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 2.5,
              dotData: FlDotData(
                show: dots || spots.length == 1,
                getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
                  radius: 3.5,
                  color: color,
                  strokeWidth: 1.2,
                  strokeColor: p.card,
                ),
              ),
              belowBarData: BarAreaData(
                show: filled,
                color: color.withValues(alpha: 0.14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TrendBarChart extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double interval;
  final String Function(int) xLabel;
  final double barWidth;
  final double height;

  const TrendBarChart({
    super.key,
    required this.values,
    required this.color,
    required this.interval,
    required this.xLabel,
    this.barWidth = 8,
    this.height = 160,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasAny = values.any((v) => v > 0);
    if (!hasAny) {
      return Container(
        height: height,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: p.border),
        ),
        child: Text(
          'Bu dönem için aktivite verisi yok',
          style: TextStyle(fontSize: 12, color: p.textSecondary),
        ),
      );
    }

    final maxVal = values.reduce(math.max);
    final maxY = math.max(10.0, (maxVal * 1.15).ceilToDouble());
    final count = values.length;

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          minY: 0,
          maxY: maxY,
          alignment: BarChartAlignment.spaceBetween,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                getTitlesWidget: (value, meta) {
                  final idx = value.round();
                  if (idx < 0 || idx >= count) return const SizedBox.shrink();
                  if (!_shouldShowXLabel(idx, count, interval)) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    space: 6,
                    child: Text(
                      xLabel(idx),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(fontSize: 10.5, color: p.textSecondary),
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                '${xLabel(group.x)}: ${rod.toY.round()} adım',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          barGroups: List<BarChartGroupData>.generate(
            count,
            (i) => BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i],
                  color: color,
                  width: barWidth,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
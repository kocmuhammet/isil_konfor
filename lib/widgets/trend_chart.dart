import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

/// Çizgi grafik (nabız, HRV, sıcaklık, konfor skoru). Veri yoksa not gösterir.
class TrendLineChart extends StatelessWidget {
  final List<FlSpot> spots;
  final Color color;
  final double maxX;
  final double interval;
  final String Function(int index) xLabel;
  final bool dots;
  final bool filled;
  final double height;
  final double? fixedMinY;
  final double? fixedMaxY;

  const TrendLineChart({
    super.key,
    required this.spots,
    required this.color,
    required this.maxX,
    required this.interval,
    required this.xLabel,
    this.dots = false,
    this.filled = false,
    this.height = 150,
    this.fixedMinY,
    this.fixedMaxY,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (spots.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Bu aralık için veri yok',
            style: TextStyle(color: p.textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    var minY = spots.map((s) => s.y).reduce(math.min);
    var maxY = spots.map((s) => s.y).reduce(math.max);
    var pad = (maxY - minY) * 0.25;
    if (pad < 1) pad = 1;
    minY = fixedMinY ?? minY - pad;
    maxY = fixedMaxY ?? maxY + pad;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX <= 0 ? 1 : maxX,
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  if (value != value.roundToDouble()) return const SizedBox.shrink();
                  final i = value.toInt();
                  if (i < 0 || i > maxX) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      xLabel(i),
                      style: TextStyle(fontSize: 10, color: p.textSecondary),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: color,
              barWidth: 3,
              isStrokeCapRound: true,
              dotData: FlDotData(show: dots || spots.length == 1),
              belowBarData: BarAreaData(
                show: filled,
                color: color.withOpacity(0.15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sütun grafik (adım / aktivite).
class TrendBarChart extends StatelessWidget {
  final List<double> values;
  final Color color;
  final double interval;
  final String Function(int index) xLabel;
  final double barWidth;
  final double height;

  const TrendBarChart({
    super.key,
    required this.values,
    required this.color,
    required this.interval,
    required this.xLabel,
    this.barWidth = 10,
    this.height = 150,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final maxV = values.isEmpty ? 0.0 : values.reduce(math.max);
    if (maxV <= 0) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Bu aralık için veri yok',
            style: TextStyle(color: p.textSecondary, fontSize: 12),
          ),
        ),
      );
    }

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          minY: 0,
          maxY: maxV * 1.15,
          gridData: FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  if (value != value.roundToDouble()) return const SizedBox.shrink();
                  final i = value.toInt();
                  if (i < 0 || i >= values.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      xLabel(i),
                      style: TextStyle(fontSize: 10, color: p.textSecondary),
                    ),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: values[i],
                    color: color,
                    width: barWidth,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

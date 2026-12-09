import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../utils/app_theme.dart';

class TrendLineChart extends StatelessWidget {
  final List<FlSpot> spots;
  final Color color;
  final double maxX;
  final double interval;
  final String Function(int index) xLabel;
  final bool dots;
  final bool filled;

  const TrendLineChart({
    super.key,
    required this.spots,
    required this.color,
    required this.maxX,
    required this.interval,
    required this.xLabel,
    this.dots = false,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (spots.isEmpty) {
      return SizedBox(
        height: 150,
        child: Center(
          child: Text('Veri bulunamadı', style: TextStyle(fontSize: 12, color: p.textSecondary)),
        ),
      );
    }

    return SizedBox(
      height: 160,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: maxX < 0 ? 0 : maxX,
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: p.border.withValues(alpha: 0.6),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (v, _) => Text(
                  v.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: interval <= 0 ? 1 : interval,
                getTitlesWidget: (v, _) {
                  final idx = v.round();
                  if (idx < 0) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      xLabel(idx),
                      style: TextStyle(fontSize: 10, color: p.textSecondary),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: color,
              barWidth: 2.5,
              dotData: FlDotData(show: dots),
              belowBarData: BarAreaData(
                show: filled,
                color: color.withValues(alpha: 0.16),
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
  final String Function(int index) xLabel;
  final double barWidth;

  const TrendBarChart({
    super.key,
    required this.values,
    required this.color,
    required this.interval,
    required this.xLabel,
    this.barWidth = 10,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasAny = values.any((v) => v > 0);
    if (!hasAny) {
      return SizedBox(
        height: 150,
        child: Center(
          child: Text('Aktivite verisi yok', style: TextStyle(fontSize: 12, color: p.textSecondary)),
        ),
      );
    }

    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: p.border.withValues(alpha: 0.6),
              strokeWidth: 1,
            ),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (v, _) => Text(
                  v.toInt().toString(),
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final idx = v.toInt();
                  final step = interval <= 0 ? 1 : interval.round();
                  if (idx < 0 || idx >= values.length || idx % step != 0) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      xLabel(idx),
                      style: TextStyle(fontSize: 10, color: p.textSecondary),
                    ),
                  );
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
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
          ],
        ),
      ),
    );
  }
}
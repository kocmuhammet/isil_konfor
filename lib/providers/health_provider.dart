import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:health/health.dart';

import '../models/biometrics_model.dart';
import '../utils/tr_date.dart';

/// Seçilen dönem (Gün / Hafta / Ay) için Health Connect'ten çekilen geçmiş saat verileri.
class WatchPeriodHistory {
  final bool connected;
  final List<double> hrBuckets; // saatlik (24) veya günlük (7/30) ortalama nabız
  final List<double> hrvBuckets; // destekleyen saatler için opsiyonel HRV (ms)
  final List<double> tempBuckets; // saat verisinden türetilmiş tahmini sıcaklık (°C)
  final List<double> stepBuckets; // saatlik veya günlük adım
  final List<double> calorieBuckets; // saatlik veya günlük aktif kalori (kcal)
  final List<double> activeMinuteBuckets; // saatlik veya günlük aktif süre (dk)
  final List<double> sleepBuckets; // günlük uyku süresi (saat)
  final int totalSteps;
  final double totalCalories;
  final int totalActiveMinutes;
  final double avgSleepHours;

  const WatchPeriodHistory({
    required this.connected,
    required this.hrBuckets,
    required this.hrvBuckets,
    required this.tempBuckets,
    required this.stepBuckets,
    required this.calorieBuckets,
    required this.activeMinuteBuckets,
    required this.sleepBuckets,
    required this.totalSteps,
    required this.totalCalories,
    required this.totalActiveMinutes,
    required this.avgSleepHours,
  });

  factory WatchPeriodHistory.empty(int count, {bool connected = false}) => WatchPeriodHistory(
        connected: connected,
        hrBuckets: List<double>.filled(count, 0),
        hrvBuckets: List<double>.filled(count, 0),
        tempBuckets: List<double>.filled(count, 0),
        stepBuckets: List<double>.filled(count, 0),
        calorieBuckets: List<double>.filled(count, 0),
        activeMinuteBuckets: List<double>.filled(count, 0),
        sleepBuckets: List<double>.filled(count, 0),
        totalSteps: 0,
        totalCalories: 0,
        totalActiveMinutes: 0,
        avgSleepHours: 0,
      );
}

/// Google Health Connect üzerinden akıllı saat verilerini canlı ve geçmiş olarak okur.
class HealthConnectWatchSource {
  final Health _health = Health();
  bool _configured = false;
  bool _wasConnected = false;

  static const List<HealthDataType> _coreTypes = [
    HealthDataType.HEART_RATE,
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
  ];

  static const List<HealthDataType> _allTypes = [
    HealthDataType.HEART_RATE,
    HealthDataType.RESTING_HEART_RATE,
    HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.WORKOUT,
    HealthDataType.SLEEP_SESSION,
    HealthDataType.SLEEP_AWAKE,
  ];

  Future<void> _ensureConfigured() async {
    if (_configured) return;
    await _health.configure();
    _configured = true;
  }

  /// İzin penceresini açar ve en az bir çekirdek izin verildiyse true döner.
  Future<bool> requestPermissions() async {
    try {
      await _ensureConfigured();

      bool granted = false;
      try {
        granted = await _health.requestAuthorization(_allTypes);
      } catch (_) {
        granted = false;
      }

      if (!granted) {
        try {
          granted = await _health.requestAuthorization(_coreTypes);
        } catch (_) {
          granted = false;
        }
      }

      if (granted) {
        _wasConnected = true;
        return true;
      }
      return await isConnected();
    } catch (_) {
      return false;
    }
  }

  /// Health Connect üzerinde herhangi bir çekirdek okuma izni verilmiş mi?
  Future<bool> isConnected() async {
    try {
      await _ensureConfigured();

      for (final type in const [
        HealthDataType.HEART_RATE,
        HealthDataType.RESTING_HEART_RATE,
        HealthDataType.STEPS,
        HealthDataType.SLEEP_SESSION,
      ]) {
        try {
          final ok = await _health.hasPermissions([type]);
          if (ok == true) {
            _wasConnected = true;
            return true;
          }
        } catch (_) {}
      }

      // Bazı Android 14/15 (HyperOS) sürümlerinde hasPermissions null/false dönebilir;
      // son 24 saatte veri okunabiliyorsa izin verilmiş demektir.
      final now = DateTime.now();
      final probe = await _safeFetch(
        types: [HealthDataType.HEART_RATE, HealthDataType.STEPS],
        startTime: now.subtract(const Duration(hours: 24)),
        endTime: now.add(const Duration(minutes: 5)),
      );
      if (probe.isNotEmpty) {
        _wasConnected = true;
        return true;
      }

      return _wasConnected;
    } catch (_) {
      return _wasConnected;
    }
  }

  Future<List<HealthDataPoint>> _safeFetch({
    required List<HealthDataType> types,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (!endTime.isAfter(startTime)) return const [];
    try {
      return await _health.getHealthDataFromTypes(
        types: types,
        startTime: startTime,
        endTime: endTime,
      );
    } catch (_) {
      final merged = <HealthDataPoint>[];
      for (final t in types) {
        try {
          final part = await _health.getHealthDataFromTypes(
            types: [t],
            startTime: startTime,
            endTime: endTime,
          );
          merged.addAll(part);
        } catch (_) {}
      }
      return merged;
    }
  }

  static bool _isWatchSource(HealthDataPoint p) {
    final src = '${p.sourceName}${p.sourceId}'.toLowerCase();
    return src.contains('xiaomi') ||
        src.contains('mi.health') ||
        src.contains('wear') ||
        src.contains('zepp') ||
        src.contains('huawei') ||
        src.contains('samsung') ||
        src.contains('garmin') ||
        src.contains('fitbit') ||
        src.contains('watch');
  }

  /// Birden fazla cihaz/uygulama (saat + telefon) yazıyorsa yalnızca birincil saat
  /// kaynağını seçer ve çakışan gün sonu özet kayıtlarını ayıklar.
  static List<HealthDataPoint> _deduplicateNumericIntervals(
    List<HealthDataPoint> rawPoints,
    HealthDataType targetType,
  ) {
    final valid = rawPoints
        .where((p) =>
            p.type == targetType &&
            p.value is NumericHealthValue &&
            (p.value as NumericHealthValue).numericValue > 0 &&
            !p.dateTo.isBefore(p.dateFrom))
        .toList();

    if (valid.isEmpty) return const [];

    final bySource = <String, List<HealthDataPoint>>{};
    for (final p in valid) {
      final key = p.sourceId.isNotEmpty ? p.sourceId : p.sourceName;
      (bySource[key] ??= []).add(p);
    }

    List<HealthDataPoint> selectedSourcePoints;
    if (bySource.length == 1) {
      selectedSourcePoints = bySource.values.first;
    } else {
      final watchEntries =
          bySource.entries.where((e) => e.value.any(_isWatchSource)).toList();
      final pool = watchEntries.isNotEmpty ? watchEntries : bySource.entries.toList();
      pool.sort((a, b) {
        final sumA = a.value.fold<double>(
            0, (s, p) => s + (p.value as NumericHealthValue).numericValue.toDouble());
        final sumB = b.value.fold<double>(
            0, (s, p) => s + (p.value as NumericHealthValue).numericValue.toDouble());
        return sumB.compareTo(sumA);
      });
      selectedSourcePoints = pool.first.value;
    }

    final seenExact = <String>{};
    final unique = <HealthDataPoint>[];
    for (final p in selectedSourcePoints) {
      final v = (p.value as NumericHealthValue).numericValue.toDouble();
      final sig =
          '${p.dateFrom.millisecondsSinceEpoch}_${p.dateTo.millisecondsSinceEpoch}_${v.toStringAsFixed(2)}';
      if (seenExact.add(sig)) {
        unique.add(p);
      }
    }

    unique.sort((a, b) {
      final cmp = a.dateFrom.compareTo(b.dateFrom);
      if (cmp != 0) return cmp;
      return b.dateTo.difference(b.dateFrom).compareTo(a.dateTo.difference(a.dateFrom));
    });

    final result = <HealthDataPoint>[];
    for (var i = 0; i < unique.length; i++) {
      final curr = unique[i];
      final durMins = curr.dateTo.difference(curr.dateFrom).inMinutes;
      final currVal = (curr.value as NumericHealthValue).numericValue.toDouble();

      if (durMins > 90) {
        double innerSum = 0;
        for (var j = 0; j < unique.length; j++) {
          if (i == j) continue;
          final other = unique[j];
          final otherDur = other.dateTo.difference(other.dateFrom).inMinutes;
          if (otherDur < durMins &&
              !other.dateFrom.isBefore(curr.dateFrom) &&
              !other.dateTo.isAfter(curr.dateTo)) {
            innerSum += (other.value as NumericHealthValue).numericValue.toDouble();
          }
        }
        if (innerSum >= currVal * 0.5) {
          continue;
        }
      }
      result.add(curr);
    }

    return result;
  }

  /// Tek bir adım veya kalori kaydını kapsadığı saat/gün dilimlerine orantılı dağıtır.
  static void _distributePointToBuckets({
    required HealthDataPoint point,
    required double value,
    required DateTime rangeStart,
    required int count,
    required bool isDay,
    required List<double> buckets,
  }) {
    final pFrom = point.dateFrom.toLocal();
    final pTo = point.dateTo.toLocal();
    final start = pFrom.isBefore(rangeStart) ? rangeStart : pFrom;
    final end = pTo.isAfter(start) ? pTo : start.add(const Duration(minutes: 1));
    final totalMs = end.difference(start).inMilliseconds;
    if (totalMs <= 0) return;

    for (var i = 0; i < count; i++) {
      final bStart = isDay
          ? DateTime(rangeStart.year, rangeStart.month, rangeStart.day, i)
          : addDays(rangeStart, i);
      final bEnd = isDay
          ? bStart.add(const Duration(hours: 1))
          : addDays(rangeStart, i + 1);

      if (!end.isAfter(bStart) || !start.isBefore(bEnd)) continue;

      final ovStart = start.isAfter(bStart) ? start : bStart;
      final ovEnd = end.isBefore(bEnd) ? end : bEnd;
      final ovMs = ovEnd.difference(ovStart).inMilliseconds;
      if (ovMs > 0) {
        buckets[i] += value * (ovMs / totalMs);
      }
    }
  }

  /// Verilen zaman aralığı için tekilleştirilmiş net adım sayısını döner.
  Future<int> fetchDeduplicatedSteps(DateTime startTime, DateTime endTime) async {
    try {
      await _ensureConfigured();
      if (!endTime.isAfter(startTime)) return 0;

      final rawPoints = await _safeFetch(
        types: [HealthDataType.STEPS],
        startTime: startTime,
        endTime: endTime,
      );
      final cleanPoints = _deduplicateNumericIntervals(rawPoints, HealthDataType.STEPS);
      final sum = cleanPoints.fold<double>(
        0,
        (s, p) => s + (p.value as NumericHealthValue).numericValue.toDouble(),
      );
      if (sum > 0) return sum.round();

      return await _health.getTotalStepsInInterval(startTime, endTime) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Yalnızca akıllı saatten gelen gerçek nabız ve kalori/adım verilerinden vücut sıcaklığı kestirir.
  static double estimateBodyTemp({
    required int heartRate,
    required double activeCalories,
    required int steps,
  }) {
    if (heartRate <= 0 && activeCalories <= 0 && steps <= 0) return 0.0;
    final baseHr = heartRate > 0 ? heartRate : 70;
    final hrLift = ((baseHr - 68).clamp(0, 85) / 85.0) * 0.65;
    final metabolicLift = ((activeCalories / 500.0) + (steps / 12000.0)).clamp(0.0, 0.45);
    return double.parse((36.3 + hrLift + metabolicLift).toStringAsFixed(1));
  }

  /// Çakışan uyku oturumlarını birleştirir ve net uyku saatini hesaplar.
  static double _netSleepHoursForWakeDay({
    required DateTime wakeDay,
    required List<HealthDataPoint> points,
  }) {
    final daySessions = points
        .where((p) =>
            p.type == HealthDataType.SLEEP_SESSION &&
            dateOnly(p.dateTo.toLocal()) == wakeDay &&
            p.dateTo.isAfter(p.dateFrom))
        .toList();

    if (daySessions.isEmpty) return 0.0;

    final watchSessions = daySessions.where(_isWatchSource).toList();
    final selected = watchSessions.isNotEmpty ? watchSessions : daySessions;

    final mergedSleep = _mergeIntervals(
      selected.map((p) => (p.dateFrom.toLocal(), p.dateTo.toLocal())).toList(),
    );

    var totalMinutes = mergedSleep.fold<int>(
      0,
      (sum, seg) => sum + seg.$2.difference(seg.$1).inMinutes,
    );

    final awakeIntervals = points
        .where((p) =>
            p.type == HealthDataType.SLEEP_AWAKE &&
            p.dateTo.isAfter(p.dateFrom))
        .map((p) => (p.dateFrom.toLocal(), p.dateTo.toLocal()))
        .toList();

    if (awakeIntervals.isNotEmpty) {
      final mergedAwake = _mergeIntervals(awakeIntervals);
      for (final a in mergedAwake) {
        for (final s in mergedSleep) {
          final overlapStart = a.$1.isAfter(s.$1) ? a.$1 : s.$1;
          final overlapEnd = a.$2.isBefore(s.$2) ? a.$2 : s.$2;
          if (overlapEnd.isAfter(overlapStart)) {
            totalMinutes -= overlapEnd.difference(overlapStart).inMinutes;
          }
        }
      }
    }

    if (totalMinutes <= 0) return 0.0;
    return double.parse((totalMinutes / 60.0).toStringAsFixed(1));
  }

  static List<(DateTime, DateTime)> _mergeIntervals(
    List<(DateTime, DateTime)> intervals,
  ) {
    if (intervals.isEmpty) return const [];
    final sorted = [...intervals]..sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(DateTime, DateTime)>[sorted.first];

    for (var i = 1; i < sorted.length; i++) {
      final curr = sorted[i];
      final last = merged.last;
      if (!curr.$1.isAfter(last.$2)) {
        final newEnd = curr.$2.isAfter(last.$2) ? curr.$2 : last.$2;
        merged[merged.length - 1] = (last.$1, newEnd);
      } else {
        merged.add(curr);
      }
    }
    return merged;
  }

  static (int, DateTime?) _extractLatestHeartRate(List<HealthDataPoint> points) {
    int latestHr = 0;
    DateTime? latestHrTime;

    for (final p in points) {
      if ((p.type == HealthDataType.HEART_RATE ||
              p.type == HealthDataType.RESTING_HEART_RATE) &&
          p.value is NumericHealthValue) {
        final v = (p.value as NumericHealthValue).numericValue.round();
        final t = p.dateTo.toLocal();
        if (v > 0 && (latestHrTime == null || !t.isBefore(latestHrTime))) {
          latestHrTime = t;
          latestHr = v;
        }
      }
    }
    return (latestHr, latestHrTime);
  }

  /// Bugünün canlı ve özet saat verilerini çeker. Saat bağlı değilse tüm veriler 0 döner.
  Future<Biometrics> fetchTodayBiometrics() async {
    final connected = await isConnected();
    if (!connected) {
      return Biometrics.disconnected(
        note: 'Health Connect okuma izni verilmedi.',
      );
    }

    try {
      final now = DateTime.now();
      final queryEnd = now.add(const Duration(minutes: 5));
      final startOfDay = dateOnly(now);
      final rolling24hStart = now.subtract(const Duration(hours: 24));
      final sleepWindowStart = startOfDay.subtract(const Duration(hours: 12));

      // Önce bugün 00:00 sonrası nabız kayıtlarını çek
      var hrPoints = await _safeFetch(
        types: [
          HealthDataType.HEART_RATE,
          HealthDataType.RESTING_HEART_RATE,
        ],
        startTime: startOfDay,
        endTime: queryEnd,
      );

      var (latestHr, latestHrTime) = _extractLatestHeartRate(hrPoints);

      // Bugün henüz senkronize olmadıysa son 24 saatteki en güncel saat nabzını al
      if (latestHr == 0) {
        hrPoints = await _safeFetch(
          types: [
            HealthDataType.HEART_RATE,
            HealthDataType.RESTING_HEART_RATE,
          ],
          startTime: rolling24hStart,
          endTime: queryEnd,
        );
        (latestHr, latestHrTime) = _extractLatestHeartRate(hrPoints);
      }

      final dayPoints = await _safeFetch(
        types: [
          HealthDataType.STEPS,
          HealthDataType.ACTIVE_ENERGY_BURNED,
          HealthDataType.WORKOUT,
        ],
        startTime: startOfDay,
        endTime: queryEnd,
      );

      final hrvPoints = await _safeFetch(
        types: [HealthDataType.HEART_RATE_VARIABILITY_RMSSD],
        startTime: rolling24hStart,
        endTime: queryEnd,
      );

      final sleepPoints = await _safeFetch(
        types: [HealthDataType.SLEEP_SESSION, HealthDataType.SLEEP_AWAKE],
        startTime: sleepWindowStart,
        endTime: queryEnd,
      );

      int latestHrv = 0;
      DateTime? latestHrvTime;
      int explicitExerciseMins = 0;

      for (final p in dayPoints) {
        if (p.type == HealthDataType.WORKOUT) {
          final mins = p.dateTo.difference(p.dateFrom).inMinutes;
          if (mins > 0) explicitExerciseMins += mins;
        }
      }

      final cleanStepPoints = _deduplicateNumericIntervals(dayPoints, HealthDataType.STEPS);
      final cleanCalPoints =
          _deduplicateNumericIntervals(dayPoints, HealthDataType.ACTIVE_ENERGY_BURNED);

      int totalSteps = 0;
      final activeStepMinutes = <int>{};
      for (final p in cleanStepPoints) {
        final v = (p.value as NumericHealthValue).numericValue.round();
        totalSteps += v;
        if (v >= 25) {
          final startMin = p.dateFrom.toLocal().difference(startOfDay).inMinutes;
          final endMin =
              math.max(startMin + 1, p.dateTo.toLocal().difference(startOfDay).inMinutes);
          for (var m = startMin; m < endMin && m < 1440; m++) {
            if (m >= 0) activeStepMinutes.add(m);
          }
        }
      }

      if (totalSteps == 0) {
        try {
          totalSteps = await _health.getTotalStepsInInterval(startOfDay, now) ?? 0;
        } catch (_) {}
      }

      final totalCalories = cleanCalPoints.fold<double>(
        0,
        (s, p) => s + (p.value as NumericHealthValue).numericValue.toDouble(),
      );

      for (final p in hrvPoints) {
        if (p.type == HealthDataType.HEART_RATE_VARIABILITY_RMSSD &&
            p.value is NumericHealthValue) {
          final v = (p.value as NumericHealthValue).numericValue.round();
          final t = p.dateTo.toLocal();
          if (v > 0 && (latestHrvTime == null || !t.isBefore(latestHrvTime))) {
            latestHrvTime = t;
            latestHrv = v;
          }
        }
      }

      final sleepHours = _netSleepHoursForWakeDay(
        wakeDay: startOfDay,
        points: sleepPoints,
      );

      final activeMinutes =
          explicitExerciseMins > 0 ? explicitExerciseMins : activeStepMinutes.length;

      final estimatedTemp = estimateBodyTemp(
        heartRate: latestHr,
        activeCalories: totalCalories,
        steps: totalSteps,
      );

      final diag = latestHr == 0
          ? 'Health Connect bağlı; saat uygulamasından (Mi Fitness) nabız senkronizasyonu bekleniyor.'
          : '';

      return Biometrics(
        connected: true,
        heartRate: latestHr,
        bodyTemp: estimatedTemp,
        hrv: latestHrv,
        steps: totalSteps,
        activeCalories: double.parse(totalCalories.toStringAsFixed(1)),
        activeMinutes: activeMinutes,
        sleepHours: sleepHours,
        updatedAt: latestHrTime ?? now,
        sourceLabel: 'Akıllı Saat (Health Connect)',
        diagnosticNote: diag,
      );
    } catch (_) {
      return Biometrics.disconnected(
        note: 'Health Connect verisi okunurken hata oluştu.',
      );
    }
  }

  /// Seçilen Gün / Hafta / Ay aralığı için Health Connect'ten geçmiş tüm saat verilerini çeker.
  Future<WatchPeriodHistory> fetchPeriodHistory({
    required DateTime rangeStart,
    required int count,
    required bool isDay,
  }) async {
    final connected = await isConnected();
    if (!connected) return WatchPeriodHistory.empty(count, connected: false);

    final now = DateTime.now();
    final rangeEnd = isDay
        ? DateTime(rangeStart.year, rangeStart.month, rangeStart.day, 23, 59, 59)
        : addDays(rangeStart, count);
    final effectiveEnd = rangeEnd.isAfter(now) ? now : rangeEnd;

    if (!effectiveEnd.isAfter(rangeStart)) {
      return WatchPeriodHistory.empty(count, connected: true);
    }

    final queryEnd = effectiveEnd.add(const Duration(minutes: 5));

    final hrSum = List<double>.filled(count, 0);
    final hrCount = List<int>.filled(count, 0);
    final hrvSum = List<double>.filled(count, 0);
    final hrvCount = List<int>.filled(count, 0);
    final stepBuckets = List<double>.filled(count, 0);
    final calBuckets = List<double>.filled(count, 0);
    final activeMinBuckets = List<double>.filled(count, 0);
    final sleepBuckets = List<double>.filled(isDay ? 1 : count, 0);

    final hrPoints = await _safeFetch(
      types: [
        HealthDataType.HEART_RATE,
        HealthDataType.RESTING_HEART_RATE,
      ],
      startTime: rangeStart,
      endTime: queryEnd,
    );

    final points = await _safeFetch(
      types: [
        HealthDataType.HEART_RATE_VARIABILITY_RMSSD,
        HealthDataType.STEPS,
        HealthDataType.ACTIVE_ENERGY_BURNED,
        HealthDataType.WORKOUT,
      ],
      startTime: rangeStart,
      endTime: queryEnd,
    );

    final sleepPoints = await _safeFetch(
      types: [HealthDataType.SLEEP_SESSION, HealthDataType.SLEEP_AWAKE],
      startTime: rangeStart.subtract(const Duration(hours: 12)),
      endTime: queryEnd,
    );

    int bucketIndex(DateTime rawDt) {
      final dt = rawDt.toLocal();
      if (isDay) {
        if (dateOnly(dt) != rangeStart) return -1;
        return dt.hour.clamp(0, 23);
      }
      final idx = dateOnly(dt).difference(rangeStart).inDays;
      return (idx >= 0 && idx < count) ? idx : -1;
    }

    final stepMinuteSets = List<Set<int>>.generate(count, (_) => <int>{});
    final explicitActBuckets = List<double>.filled(count, 0);

    for (final p in hrPoints) {
      var idx = bucketIndex(p.dateFrom);
      if (idx < 0) idx = bucketIndex(p.dateTo);
      if (idx < 0) continue;

      if ((p.type == HealthDataType.HEART_RATE ||
              p.type == HealthDataType.RESTING_HEART_RATE) &&
          p.value is NumericHealthValue) {
        final v = (p.value as NumericHealthValue).numericValue.toDouble();
        if (v > 0) {
          hrSum[idx] += v;
          hrCount[idx]++;
        }
      }
    }

    for (final p in points) {
      var idx = bucketIndex(p.dateFrom);
      if (idx < 0) idx = bucketIndex(p.dateTo);
      if (idx < 0) continue;

      if (p.type == HealthDataType.HEART_RATE_VARIABILITY_RMSSD &&
          p.value is NumericHealthValue) {
        final v = (p.value as NumericHealthValue).numericValue.toDouble();
        if (v > 0) {
          hrvSum[idx] += v;
          hrvCount[idx]++;
        }
      } else if (p.type == HealthDataType.WORKOUT) {
        final mins = p.dateTo.difference(p.dateFrom).inMinutes;
        if (mins > 0) explicitActBuckets[idx] += mins.toDouble();
      }
    }

    final cleanStepPoints = _deduplicateNumericIntervals(points, HealthDataType.STEPS);
    for (final p in cleanStepPoints) {
      final v = (p.value as NumericHealthValue).numericValue.toDouble();
      _distributePointToBuckets(
        point: p,
        value: v,
        rangeStart: rangeStart,
        count: count,
        isDay: isDay,
        buckets: stepBuckets,
      );
      final idx = bucketIndex(p.dateFrom);
      if (idx >= 0 && v >= 25) {
        final startMin = p.dateFrom.toLocal().millisecondsSinceEpoch ~/ 60000;
        final endMin =
            math.max(startMin + 1, p.dateTo.toLocal().millisecondsSinceEpoch ~/ 60000);
        for (var m = startMin; m < endMin && m - startMin < 60; m++) {
          stepMinuteSets[idx].add(m);
        }
      }
    }

    for (var i = 0; i < count; i++) {
      stepBuckets[i] = stepBuckets[i].roundToDouble();
    }

    int totalSteps = stepBuckets.fold<double>(0, (a, b) => a + b).round();
    if (totalSteps == 0) {
      try {
        totalSteps = await _health.getTotalStepsInInterval(rangeStart, effectiveEnd) ?? 0;
      } catch (_) {}
    }

    final cleanCalPoints =
        _deduplicateNumericIntervals(points, HealthDataType.ACTIVE_ENERGY_BURNED);
    for (final p in cleanCalPoints) {
      final v = (p.value as NumericHealthValue).numericValue.toDouble();
      _distributePointToBuckets(
        point: p,
        value: v,
        rangeStart: rangeStart,
        count: count,
        isDay: isDay,
        buckets: calBuckets,
      );
    }

    if (isDay) {
      sleepBuckets[0] = _netSleepHoursForWakeDay(
        wakeDay: rangeStart,
        points: sleepPoints,
      );
    } else {
      for (var i = 0; i < count; i++) {
        sleepBuckets[i] = _netSleepHoursForWakeDay(
          wakeDay: addDays(rangeStart, i),
          points: sleepPoints,
        );
      }
    }

    final hrBuckets = List<double>.filled(count, 0);
    final hrvBuckets = List<double>.filled(count, 0);
    final tempBuckets = List<double>.filled(count, 0);

    for (var i = 0; i < count; i++) {
      hrBuckets[i] = hrCount[i] > 0 ? (hrSum[i] / hrCount[i]).roundToDouble() : 0;
      hrvBuckets[i] = hrvCount[i] > 0 ? (hrvSum[i] / hrvCount[i]).roundToDouble() : 0;
      activeMinBuckets[i] = explicitActBuckets[i] > 0
          ? explicitActBuckets[i]
          : stepMinuteSets[i].length.toDouble();

      if (hrBuckets[i] > 0 || calBuckets[i] > 0 || stepBuckets[i] > 0) {
        tempBuckets[i] = estimateBodyTemp(
          heartRate: hrBuckets[i].round(),
          activeCalories: calBuckets[i],
          steps: stepBuckets[i].round(),
        );
      }
    }

    final totalCalories = calBuckets.fold<double>(0, (a, b) => a + b);
    final totalActiveMinutes = activeMinBuckets.fold<double>(0, (a, b) => a + b).round();
    final sleepDays = sleepBuckets.where((s) => s > 0).toList();
    final avgSleep = sleepDays.isEmpty
        ? 0.0
        : sleepDays.reduce((a, b) => a + b) / sleepDays.length;

    return WatchPeriodHistory(
      connected: true,
      hrBuckets: hrBuckets,
      hrvBuckets: hrvBuckets,
      tempBuckets: tempBuckets,
      stepBuckets: stepBuckets,
      calorieBuckets: calBuckets,
      activeMinuteBuckets: activeMinBuckets,
      sleepBuckets: sleepBuckets,
      totalSteps: totalSteps,
      totalCalories: totalCalories,
      totalActiveMinutes: totalActiveMinutes,
      avgSleepHours: double.parse(avgSleep.toStringAsFixed(1)),
    );
  }
}

final watchSourceProvider = Provider<HealthConnectWatchSource>(
  (ref) => HealthConnectWatchSource(),
);

class BiometricsNotifier extends StateNotifier<Biometrics> with WidgetsBindingObserver {
  BiometricsNotifier(this._source) : super(Biometrics.disconnected()) {
    WidgetsBinding.instance.addObserver(this);
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) => _tick());
  }

  final HealthConnectWatchSource _source;
  late Timer _timer;
  bool _isFetching = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _tick();
    }
  }

  Future<bool> connectWatch() async {
    final granted = await _source.requestPermissions();
    await _tick();
    return granted;
  }

  Future<void> refreshNow() => _tick();

  Future<void> _tick() async {
    if (_isFetching || !mounted) return;
    _isFetching = true;
    try {
      final data = await _source.fetchTodayBiometrics();
      if (!mounted) return;
      state = data;
    } finally {
      _isFetching = false;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer.cancel();
    super.dispose();
  }
}

final biometricsProvider = StateNotifierProvider<BiometricsNotifier, Biometrics>(
  (ref) => BiometricsNotifier(ref.watch(watchSourceProvider)),
);

final heartRateProvider = Provider<int>(
  (ref) => ref.watch(biometricsProvider.select((b) => b.heartRate)),
);
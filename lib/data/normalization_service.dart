import 'dart:math' as math;

import '../models/series.dart';

enum NormalizationMode { zScore, percentChange }

NormalizationMode normalizationModeFromWire(String value) {
  return switch (value) {
    'zScore' => NormalizationMode.zScore,
    'percentChange' => NormalizationMode.percentChange,
    _ => throw FormatException('Unknown normalization mode "$value".'),
  };
}

String normalizationModeToWire(NormalizationMode value) {
  return switch (value) {
    NormalizationMode.zScore => 'zScore',
    NormalizationMode.percentChange => 'percentChange',
  };
}

final class NormalizedPoint {
  const NormalizedPoint({
    required this.timestamp,
    required this.rawValue,
    required this.normalizedValue,
    required this.isStale,
  });

  final DateTime timestamp;
  final double rawValue;
  final double normalizedValue;
  final bool isStale;
}

final class NormalizedSeries {
  NormalizedSeries({
    required this.seriesId,
    required this.label,
    required this.unit,
    required List<NormalizedPoint> points,
  }) : points = List<NormalizedPoint>.unmodifiable(points);

  final String seriesId;
  final String label;
  final String unit;
  final List<NormalizedPoint> points;
}

final class NormalizedOverlayResult {
  NormalizedOverlayResult({
    required this.mode,
    required this.base,
    required List<NormalizedSeries> overlays,
  }) : overlays = List<NormalizedSeries>.unmodifiable(overlays);

  final NormalizationMode mode;
  final NormalizedSeries base;
  final List<NormalizedSeries> overlays;
}

final class NormalizationService {
  const NormalizationService();

  NormalizedOverlayResult zScore({
    required DataSeries baseSeries,
    required List<DataSeries> overlaySeries,
  }) {
    return align(
      baseSeries: baseSeries,
      overlaySeries: overlaySeries,
      mode: NormalizationMode.zScore,
    );
  }

  NormalizedOverlayResult percentChange({
    required DataSeries baseSeries,
    required List<DataSeries> overlaySeries,
  }) {
    return align(
      baseSeries: baseSeries,
      overlaySeries: overlaySeries,
      mode: NormalizationMode.percentChange,
    );
  }

  NormalizedOverlayResult align({
    required DataSeries baseSeries,
    required List<DataSeries> overlaySeries,
    NormalizationMode mode = NormalizationMode.zScore,
  }) {
    final allSeries = <DataSeries>[baseSeries, ...overlaySeries];
    final pointMaps = [
      for (final series in allSeries) _pointsByDay(series.points),
    ];
    final commonDays = _commonDays(pointMaps);

    NormalizedSeries normalizeSeries(DataSeries series, int index) {
      final map = pointMaps[index];
      final points = [for (final day in commonDays) map[day]!];
      final values = [for (final point in points) point.value];
      final normalized = switch (mode) {
        NormalizationMode.zScore => _zScores(values),
        NormalizationMode.percentChange => _percentChanges(values),
      };

      return NormalizedSeries(
        seriesId: series.id,
        label: series.label,
        unit: series.unit,
        points: [
          for (var i = 0; i < points.length; i += 1)
            NormalizedPoint(
              timestamp: _dayFromKey(commonDays[i]),
              rawValue: points[i].value,
              normalizedValue: normalized[i],
              isStale:
                  points[i].isStale ||
                  series.staleRanges.any(
                    (range) => range.contains(_dayFromKey(commonDays[i])),
                  ),
            ),
        ],
      );
    }

    return NormalizedOverlayResult(
      mode: mode,
      base: normalizeSeries(baseSeries, 0),
      overlays: [
        for (var i = 0; i < overlaySeries.length; i += 1)
          normalizeSeries(overlaySeries[i], i + 1),
      ],
    );
  }

  Map<int, SeriesPoint> _pointsByDay(List<SeriesPoint> points) {
    return <int, SeriesPoint>{
      for (final point in points) _dayKey(point.timestamp): point,
    };
  }

  List<int> _commonDays(List<Map<int, SeriesPoint>> pointMaps) {
    if (pointMaps.isEmpty) {
      return const <int>[];
    }
    final common = pointMaps.first.keys.toSet();
    for (final map in pointMaps.skip(1)) {
      common.retainWhere(map.containsKey);
    }
    return common.toList()..sort();
  }

  List<double> _zScores(List<double> values) {
    if (values.isEmpty) {
      return const <double>[];
    }
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values
            .map((value) => math.pow(value - mean, 2).toDouble())
            .reduce((a, b) => a + b) /
        values.length;
    final stdDev = math.sqrt(variance);
    if (stdDev == 0) {
      return List<double>.filled(values.length, 0);
    }
    return [for (final value in values) (value - mean) / stdDev];
  }

  List<double> _percentChanges(List<double> values) {
    if (values.isEmpty) {
      return const <double>[];
    }
    final start = values.first;
    if (start == 0) {
      return List<double>.filled(values.length, 0);
    }
    return [for (final value in values) ((value - start) / start) * 100];
  }

  int _dayKey(DateTime timestamp) {
    final utc = timestamp.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day).millisecondsSinceEpoch;
  }

  DateTime _dayFromKey(int key) {
    return DateTime.fromMillisecondsSinceEpoch(key, isUtc: true);
  }
}

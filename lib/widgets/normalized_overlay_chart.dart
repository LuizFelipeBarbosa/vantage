import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../design/vantage_tokens.dart';
import '../render/render_data.dart';
import 'vantage_surface.dart';

class NormalizedOverlayChart extends StatelessWidget {
  const NormalizedOverlayChart({
    required this.baseSeries,
    required this.overlays,
    this.normalization = 'zScore',
    this.events = const <TimelineEvent>[],
    super.key,
  });

  final ProbabilitySeries baseSeries;
  final List<OverlaySeries> overlays;
  final String normalization;
  final List<TimelineEvent> events;

  @override
  Widget build(BuildContext context) {
    final normalized = _buildSeries();

    return VantageSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VantageSectionLabel(
            label: 'Normalized overlay',
            trailing: VantagePill(
              label: normalization,
              color: VColors.lExternal,
              icon: Icons.layers,
            ),
          ),
          const SizedBox(height: VSpace.s),
          Text(
            overlays.isEmpty
                ? baseSeries.label
                : '${baseSeries.label} vs ${overlays.map((item) => item.label).join(', ')}',
            style: vUi(20, w: FontWeight.w600),
          ),
          const SizedBox(height: VSpace.l),
          SizedBox(
            height: 232,
            child: normalized.isEmpty
                ? const _OverlayEmptyState()
                : LineChart(_chartData(normalized)),
          ),
          const SizedBox(height: VSpace.m),
          Wrap(
            spacing: VSpace.s,
            runSpacing: VSpace.s,
            children: [
              for (final series in normalized)
                VantagePill(label: series.label, color: series.color),
              if (events.isNotEmpty)
                VantagePill(
                  label: '${events.length} annotations',
                  color: VColors.lEvent,
                  icon: Icons.flag,
                ),
            ],
          ),
        ],
      ),
    );
  }

  LineChartData _chartData(List<_ChartSeries> series) {
    final allY = series.expand((item) => item.spots.map((spot) => spot.y));
    final minY = allY.fold<double>(0, (a, b) => a < b ? a : b);
    final maxY = allY.fold<double>(0, (a, b) => a > b ? a : b);
    final yPad = math.max(0.4, (maxY - minY).abs() * 0.12);
    final count = series.first.spots.length;

    return LineChartData(
      minX: 0,
      maxX: math.max(1, count - 1).toDouble(),
      minY: minY - yPad,
      maxY: maxY + yPad,
      lineTouchData: const LineTouchData(enabled: false),
      titlesData: const FlTitlesData(show: false),
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: VColors.graticule.withValues(alpha: 0.8)),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: true,
        getDrawingHorizontalLine: (value) => FlLine(
          color: VColors.graticule.withValues(alpha: 0.45),
          strokeWidth: 1,
        ),
        getDrawingVerticalLine: (value) => FlLine(
          color: VColors.graticule.withValues(alpha: 0.25),
          strokeWidth: 1,
        ),
      ),
      extraLinesData: ExtraLinesData(
        verticalLines: [
          for (final event in events)
            if (event.index >= 0 && event.index < count)
              VerticalLine(
                x: event.index.toDouble(),
                color: VColors.lEvent.withValues(alpha: 0.6),
                strokeWidth: 1,
                dashArray: const [4, 5],
              ),
        ],
      ),
      lineBarsData: [
        for (final item in series)
          LineChartBarData(
            spots: item.spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: item.color,
            barWidth: item.isBase ? 2.8 : 2.2,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: item.isBase,
              color: item.color.withValues(alpha: 0.08),
            ),
          ),
      ],
    );
  }

  List<_ChartSeries> _buildSeries() {
    final candidates =
        <({String label, Color color, List<double> points, bool base})>[
          (
            label: baseSeries.label,
            color: VColors.lBinary,
            points: baseSeries.points,
            base: true,
          ),
          for (var i = 0; i < overlays.length; i++)
            (
              label: overlays[i].label,
              color: overlays[i].color ?? _overlayColor(i),
              points: overlays[i].points,
              base: false,
            ),
        ].where((series) => series.points.isNotEmpty).toList(growable: false);

    if (candidates.isEmpty) {
      return const <_ChartSeries>[];
    }

    final count = candidates
        .map((series) => series.points.length)
        .reduce((a, b) => a < b ? a : b)
        .clamp(0, 100000)
        .toInt();
    if (count <= 1) {
      return const <_ChartSeries>[];
    }

    return [
      for (final candidate in candidates)
        _ChartSeries(
          label: candidate.label,
          color: candidate.color,
          isBase: candidate.base,
          spots:
              _normalize(candidate.points.take(count).toList(growable: false))
                  .asMap()
                  .entries
                  .map((entry) => FlSpot(entry.key.toDouble(), entry.value))
                  .toList(growable: false),
        ),
    ];
  }

  List<double> _normalize(List<double> values) {
    return switch (normalization) {
      'percentChange' => _percentChange(values),
      _ => _zScore(values),
    };
  }

  List<double> _zScore(List<double> values) {
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values
            .map((value) => math.pow(value - mean, 2).toDouble())
            .reduce((a, b) => a + b) /
        values.length;
    final std = math.sqrt(variance);
    if (std == 0) {
      return List<double>.filled(values.length, 0);
    }
    return values.map((value) => (value - mean) / std).toList(growable: false);
  }

  List<double> _percentChange(List<double> values) {
    final start = values.first;
    final denominator = start.abs() < 0.0001 ? 1 : start.abs();
    return values
        .map((value) => ((value - start) / denominator) * 100)
        .toList(growable: false);
  }

  Color _overlayColor(int index) {
    const colors = [
      VColors.lExternal,
      VColors.lNumeric,
      VColors.lMulti,
      VColors.lNews,
    ];
    return colors[index % colors.length];
  }
}

class _ChartSeries {
  const _ChartSeries({
    required this.label,
    required this.color,
    required this.spots,
    required this.isBase,
  });

  final String label;
  final Color color;
  final List<FlSpot> spots;
  final bool isBase;
}

class _OverlayEmptyState extends StatelessWidget {
  const _OverlayEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'Overlay data unavailable',
        style: vUi(14, c: VColors.textFaint),
      ),
    );
  }
}

import 'package:flutter/material.dart';

@immutable
final class MarketSummary {
  const MarketSummary({
    required this.id,
    required this.title,
    required this.category,
    required this.status,
    required this.probability,
    this.subtitle,
    this.volume,
    this.liquidity,
    this.spread,
    this.resolutionLabel,
    this.resolutionProbability,
    this.pattern,
    this.series = const <double>[],
  });

  final String id;
  final String title;
  final String category;
  final String status;
  final double probability;
  final String? subtitle;
  final String? volume;
  final String? liquidity;
  final String? spread;
  final String? resolutionLabel;
  final double? resolutionProbability;
  final String? pattern;
  final List<double> series;

  bool get isResolved => status.toLowerCase() == 'resolved';
}

@immutable
final class ProbabilitySeries {
  const ProbabilitySeries({
    required this.id,
    required this.label,
    required this.points,
    this.timestamps = const <DateTime>[],
    this.staleRanges = const <IndexRange>[],
    this.resolvedProbability,
  });

  final String id;
  final String label;
  final List<double> points;
  final List<DateTime> timestamps;
  final List<IndexRange> staleRanges;
  final double? resolvedProbability;

  bool get isEmpty => points.isEmpty;
  int get length => points.length;
}

@immutable
final class OverlaySeries {
  const OverlaySeries({
    required this.id,
    required this.label,
    required this.points,
    this.color,
    this.timestamps = const <DateTime>[],
    this.staleRanges = const <IndexRange>[],
  });

  final String id;
  final String label;
  final List<double> points;
  final Color? color;
  final List<DateTime> timestamps;
  final List<IndexRange> staleRanges;
}

@immutable
final class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.index,
    required this.label,
    this.description,
    this.sourceUrl,
  });

  final String id;
  final int index;
  final String label;
  final String? description;
  final String? sourceUrl;
}

typedef EventTick = TimelineEvent;

@immutable
final class IndexRange {
  const IndexRange(this.start, this.end);

  final int start;
  final int end;

  bool contains(int index) => index >= start && index <= end;
}

@immutable
final class LayerDescriptor {
  const LayerDescriptor({
    required this.id,
    required this.label,
    required this.color,
    this.active = true,
    this.kind = 'layer',
  });

  final String id;
  final String label;
  final Color color;
  final bool active;
  final String kind;
}

@immutable
final class EvidenceItem {
  const EvidenceItem({
    required this.label,
    required this.ref,
    this.sourceUrl,
    this.description,
    this.caveat,
  });

  final String label;
  final String ref;
  final String? sourceUrl;
  final String? description;
  final String? caveat;
}

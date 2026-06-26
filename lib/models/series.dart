import '_json.dart';

enum SeriesKind { probability, external }

SeriesKind _seriesKindFromJson(Object? value) {
  return switch (value) {
    'probability' => SeriesKind.probability,
    'external' => SeriesKind.external,
    _ => throw FormatException('Unknown series kind "$value".'),
  };
}

String _seriesKindToJson(SeriesKind value) {
  return switch (value) {
    SeriesKind.probability => 'probability',
    SeriesKind.external => 'external',
  };
}

final class SeriesPoint {
  const SeriesPoint({
    required this.timestamp,
    required this.value,
    this.open,
    this.high,
    this.low,
    this.close,
    this.volume,
    this.isStale = false,
  });

  factory SeriesPoint.fromJson(Map<String, dynamic> json) {
    return SeriesPoint(
      timestamp: readDateTime(json, 'ts'),
      value: readDouble(json, 'value'),
      open: readOptionalDouble(json, 'open'),
      high: readOptionalDouble(json, 'high'),
      low: readOptionalDouble(json, 'low'),
      close: readOptionalDouble(json, 'close'),
      volume: readOptionalInt(json, 'volume'),
      isStale: readBool(json, 'stale'),
    );
  }

  final DateTime timestamp;
  final double value;
  final double? open;
  final double? high;
  final double? low;
  final double? close;
  final int? volume;
  final bool isStale;

  Map<String, dynamic> toJson() {
    return withoutNulls(<String, dynamic>{
      'ts': dateToJson(timestamp),
      'value': value,
      'open': open,
      'high': high,
      'low': low,
      'close': close,
      'volume': volume,
      'stale': isStale ? true : null,
    });
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SeriesPoint &&
            other.timestamp == timestamp &&
            other.value == value &&
            other.open == open &&
            other.high == high &&
            other.low == low &&
            other.close == close &&
            other.volume == volume &&
            other.isStale == isStale;
  }

  @override
  int get hashCode {
    return Object.hash(
      timestamp,
      value,
      open,
      high,
      low,
      close,
      volume,
      isStale,
    );
  }
}

final class StaleRange {
  const StaleRange({
    required this.start,
    required this.end,
    required this.reason,
  });

  factory StaleRange.fromJson(Map<String, dynamic> json) {
    return StaleRange(
      start: readDateTime(json, 'start'),
      end: readDateTime(json, 'end'),
      reason: readString(json, 'reason'),
    );
  }

  final DateTime start;
  final DateTime end;
  final String reason;

  bool contains(DateTime timestamp) {
    return !timestamp.isBefore(start) && !timestamp.isAfter(end);
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'start': dateToJson(start),
      'end': dateToJson(end),
      'reason': reason,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is StaleRange &&
            other.start == start &&
            other.end == end &&
            other.reason == reason;
  }

  @override
  int get hashCode => Object.hash(start, end, reason);
}

final class DataSeries {
  DataSeries({
    required this.id,
    required this.kind,
    required this.label,
    required this.source,
    required this.unit,
    required List<SeriesPoint> points,
    this.marketId,
    List<StaleRange> staleRanges = const <StaleRange>[],
  }) : points = List<SeriesPoint>.unmodifiable(points),
       staleRanges = List<StaleRange>.unmodifiable(staleRanges);

  factory DataSeries.fromJson(Map<String, dynamic> json) {
    return DataSeries(
      id: readString(json, 'id'),
      kind: _seriesKindFromJson(json['kind']),
      label: readString(json, 'label'),
      source: readString(json, 'source'),
      unit: readString(json, 'unit'),
      marketId: readOptionalString(json, 'marketId'),
      points: readObjectList(json, 'points', SeriesPoint.fromJson),
      staleRanges: readObjectList(json, 'staleRanges', StaleRange.fromJson),
    );
  }

  final String id;
  final SeriesKind kind;
  final String label;
  final String source;
  final String unit;
  final String? marketId;
  final List<SeriesPoint> points;
  final List<StaleRange> staleRanges;

  bool get isProbability => kind == SeriesKind.probability;
  bool get isExternal => kind == SeriesKind.external;
  List<DateTime> get timestamps => [
    for (final point in points) point.timestamp,
  ];
  List<double> get values => [for (final point in points) point.value];

  Map<String, dynamic> toJson() {
    return withoutNulls(<String, dynamic>{
      'id': id,
      'kind': _seriesKindToJson(kind),
      'label': label,
      'source': source,
      'unit': unit,
      'marketId': marketId,
      'points': [for (final point in points) point.toJson()],
      'staleRanges': [for (final range in staleRanges) range.toJson()],
    });
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DataSeries &&
            other.id == id &&
            other.kind == kind &&
            other.label == label &&
            other.source == source &&
            other.unit == unit &&
            other.marketId == marketId &&
            listEquals(other.points, points) &&
            listEquals(other.staleRanges, staleRanges);
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      kind,
      label,
      source,
      unit,
      marketId,
      Object.hashAll(points),
      Object.hashAll(staleRanges),
    );
  }
}

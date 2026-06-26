import '_json.dart';

enum MarketStatus { live, resolved }

enum MarketResolution { yes, no }

MarketStatus _marketStatusFromJson(Object? value) {
  return switch (value) {
    'live' => MarketStatus.live,
    'resolved' => MarketStatus.resolved,
    _ => throw FormatException('Unknown market status "$value".'),
  };
}

String _marketStatusToJson(MarketStatus value) {
  return switch (value) {
    MarketStatus.live => 'live',
    MarketStatus.resolved => 'resolved',
  };
}

MarketResolution? _marketResolutionFromJson(Object? value) {
  return switch (value) {
    null => null,
    'yes' => MarketResolution.yes,
    'no' => MarketResolution.no,
    _ => throw FormatException('Unknown market resolution "$value".'),
  };
}

String? _marketResolutionToJson(MarketResolution? value) {
  return switch (value) {
    null => null,
    MarketResolution.yes => 'yes',
    MarketResolution.no => 'no',
  };
}

final class Market {
  Market({
    required this.id,
    required this.title,
    required this.category,
    required this.platform,
    required this.ticker,
    required this.status,
    required this.openTime,
    required this.closeTime,
    required this.probabilitySeriesId,
    required this.volume,
    required this.liquidity,
    required this.spreadBps,
    required this.rules,
    this.resolution,
    this.resolvedTime,
    List<String> eventIds = const <String>[],
    List<String> tags = const <String>[],
  }) : eventIds = List<String>.unmodifiable(eventIds),
       tags = List<String>.unmodifiable(tags);

  factory Market.fromJson(Map<String, dynamic> json) {
    return Market(
      id: readString(json, 'id'),
      title: readString(json, 'title'),
      category: readString(json, 'category'),
      platform: readString(json, 'platform'),
      ticker: readString(json, 'ticker'),
      status: _marketStatusFromJson(json['status']),
      resolution: _marketResolutionFromJson(json['resolution']),
      openTime: readDateTime(json, 'openTime'),
      closeTime: readDateTime(json, 'closeTime'),
      resolvedTime: readOptionalDateTime(json, 'resolvedTime'),
      probabilitySeriesId: readString(json, 'probabilitySeriesId'),
      volume: readInt(json, 'volume'),
      liquidity: readInt(json, 'liquidity'),
      spreadBps: readInt(json, 'spreadBps'),
      rules: readString(json, 'rules'),
      eventIds: readStringList(json, 'eventIds'),
      tags: readStringList(json, 'tags'),
    );
  }

  final String id;
  final String title;
  final String category;
  final String platform;
  final String ticker;
  final MarketStatus status;
  final MarketResolution? resolution;
  final DateTime openTime;
  final DateTime closeTime;
  final DateTime? resolvedTime;
  final String probabilitySeriesId;
  final int volume;
  final int liquidity;
  final int spreadBps;
  final String rules;
  final List<String> eventIds;
  final List<String> tags;

  bool get isResolved => status == MarketStatus.resolved;
  bool get isLive => status == MarketStatus.live;

  Map<String, dynamic> toJson() {
    return withoutNulls(<String, dynamic>{
      'id': id,
      'title': title,
      'category': category,
      'platform': platform,
      'ticker': ticker,
      'status': _marketStatusToJson(status),
      'resolution': _marketResolutionToJson(resolution),
      'openTime': dateToJson(openTime),
      'closeTime': dateToJson(closeTime),
      'resolvedTime': dateToJson(resolvedTime),
      'probabilitySeriesId': probabilitySeriesId,
      'volume': volume,
      'liquidity': liquidity,
      'spreadBps': spreadBps,
      'rules': rules,
      'eventIds': eventIds,
      'tags': tags,
    });
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Market &&
            other.id == id &&
            other.title == title &&
            other.category == category &&
            other.platform == platform &&
            other.ticker == ticker &&
            other.status == status &&
            other.resolution == resolution &&
            other.openTime == openTime &&
            other.closeTime == closeTime &&
            other.resolvedTime == resolvedTime &&
            other.probabilitySeriesId == probabilitySeriesId &&
            other.volume == volume &&
            other.liquidity == liquidity &&
            other.spreadBps == spreadBps &&
            other.rules == rules &&
            listEquals(other.eventIds, eventIds) &&
            listEquals(other.tags, tags);
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      title,
      category,
      platform,
      ticker,
      status,
      resolution,
      openTime,
      closeTime,
      resolvedTime,
      probabilitySeriesId,
      volume,
      liquidity,
      spreadBps,
      rules,
      Object.hashAll(eventIds),
      Object.hashAll(tags),
    );
  }
}

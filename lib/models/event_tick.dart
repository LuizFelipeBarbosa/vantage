import '_json.dart';

final class EventTick {
  EventTick({
    required this.id,
    required this.marketId,
    required this.timestamp,
    required this.label,
    required this.description,
    required this.sourceName,
    required this.sourceUrl,
    List<String> seriesIds = const <String>[],
  }) : seriesIds = List<String>.unmodifiable(seriesIds);

  factory EventTick.fromJson(Map<String, dynamic> json) {
    return EventTick(
      id: readString(json, 'id'),
      marketId: readString(json, 'marketId'),
      timestamp: readDateTime(json, 'ts'),
      label: readString(json, 'label'),
      description: readString(json, 'description'),
      sourceName: readString(json, 'sourceName'),
      sourceUrl: readString(json, 'sourceUrl'),
      seriesIds: readStringList(json, 'seriesIds'),
    );
  }

  final String id;
  final String marketId;
  final DateTime timestamp;
  final String label;
  final String description;
  final String sourceName;
  final String sourceUrl;
  final List<String> seriesIds;

  String get ref => 'event:$id';

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'marketId': marketId,
      'ts': dateToJson(timestamp),
      'label': label,
      'description': description,
      'sourceName': sourceName,
      'sourceUrl': sourceUrl,
      'seriesIds': seriesIds,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is EventTick &&
            other.id == id &&
            other.marketId == marketId &&
            other.timestamp == timestamp &&
            other.label == label &&
            other.description == description &&
            other.sourceName == sourceName &&
            other.sourceUrl == sourceUrl &&
            listEquals(other.seriesIds, seriesIds);
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      marketId,
      timestamp,
      label,
      description,
      sourceName,
      sourceUrl,
      Object.hashAll(seriesIds),
    );
  }
}

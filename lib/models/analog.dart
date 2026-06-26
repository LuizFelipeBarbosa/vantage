import '_json.dart';

final class MarketAnalog {
  MarketAnalog({
    required this.marketId,
    required this.analogMarketId,
    required this.pattern,
    required this.takeaway,
    required this.similarity,
    List<String> eventIds = const <String>[],
  }) : eventIds = List<String>.unmodifiable(eventIds);

  factory MarketAnalog.fromJson(Map<String, dynamic> json) {
    return MarketAnalog(
      marketId: readString(json, 'marketId'),
      analogMarketId: readString(json, 'analogMarketId'),
      pattern: readString(json, 'pattern'),
      takeaway: readString(json, 'takeaway'),
      similarity: readDouble(json, 'similarity'),
      eventIds: readStringList(json, 'eventIds'),
    );
  }

  final String marketId;
  final String analogMarketId;
  final String pattern;
  final String takeaway;
  final double similarity;
  final List<String> eventIds;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'marketId': marketId,
      'analogMarketId': analogMarketId,
      'pattern': pattern,
      'takeaway': takeaway,
      'similarity': similarity,
      'eventIds': eventIds,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MarketAnalog &&
            other.marketId == marketId &&
            other.analogMarketId == analogMarketId &&
            other.pattern == pattern &&
            other.takeaway == takeaway &&
            other.similarity == similarity &&
            listEquals(other.eventIds, eventIds);
  }

  @override
  int get hashCode {
    return Object.hash(
      marketId,
      analogMarketId,
      pattern,
      takeaway,
      similarity,
      Object.hashAll(eventIds),
    );
  }
}

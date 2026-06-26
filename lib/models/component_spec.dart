import '_json.dart';
import 'evidence.dart';

sealed class ComponentSpec {
  const ComponentSpec();

  factory ComponentSpec.marketHero({required String marketId}) = MarketHeroSpec;

  factory ComponentSpec.probabilityTimeline({
    required String seriesId,
    List<String> annotations = const <String>[],
  }) {
    return ProbabilityTimelineSpec(
      seriesId: seriesId,
      annotations: annotations,
    );
  }

  factory ComponentSpec.outcomeReplay({
    required String marketId,
    required String seriesId,
  }) = OutcomeReplaySpec;

  factory ComponentSpec.normalizedOverlay({
    required String baseSeriesId,
    required List<String> overlayIds,
    String normalization = 'zScore',
    List<String> annotations = const <String>[],
  }) {
    return NormalizedOverlaySpec(
      baseSeriesId: baseSeriesId,
      overlayIds: overlayIds,
      normalization: normalization,
      annotations: annotations,
    );
  }

  factory ComponentSpec.agentNarrative({
    required String text,
    required Confidence confidence,
    String? caveat,
    List<Evidence> evidence = const <Evidence>[],
  }) {
    return AgentNarrativeSpec(
      text: text,
      confidence: confidence,
      caveat: caveat,
      evidence: evidence,
    );
  }

  factory ComponentSpec.similarResolved({required List<String> marketIds}) =
      SimilarResolvedSpec;

  factory ComponentSpec.evidenceDrawer({required List<String> refs}) =
      EvidenceDrawerSpec;

  factory ComponentSpec.fromJson(Map<String, dynamic> json) {
    final type = readString(json, 'type');
    return switch (type) {
      'marketHero' => MarketHeroSpec.fromJson(json),
      'probabilityTimeline' => ProbabilityTimelineSpec.fromJson(json),
      'outcomeReplay' => OutcomeReplaySpec.fromJson(json),
      'normalizedOverlay' => NormalizedOverlaySpec.fromJson(json),
      'agentNarrative' => AgentNarrativeSpec.fromJson(json),
      'similarResolved' => SimilarResolvedSpec.fromJson(json),
      'evidenceDrawer' => EvidenceDrawerSpec.fromJson(json),
      _ => UnknownComponentSpec(type: type, payload: json),
    };
  }

  String get type;
  Map<String, dynamic> toJson();
}

final class MarketHeroSpec extends ComponentSpec {
  const MarketHeroSpec({required this.marketId});

  factory MarketHeroSpec.fromJson(Map<String, dynamic> json) {
    return MarketHeroSpec(marketId: readString(json, 'marketId'));
  }

  final String marketId;

  @override
  String get type => 'marketHero';

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{'type': type, 'marketId': marketId};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is MarketHeroSpec && other.marketId == marketId;
  }

  @override
  int get hashCode => Object.hash(type, marketId);
}

final class ProbabilityTimelineSpec extends ComponentSpec {
  ProbabilityTimelineSpec({
    required this.seriesId,
    List<String> annotations = const <String>[],
  }) : annotations = List<String>.unmodifiable(annotations);

  factory ProbabilityTimelineSpec.fromJson(Map<String, dynamic> json) {
    return ProbabilityTimelineSpec(
      seriesId: readString(json, 'seriesId'),
      annotations: readStringList(json, 'annotations'),
    );
  }

  final String seriesId;
  final List<String> annotations;

  @override
  String get type => 'probabilityTimeline';

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type,
      'seriesId': seriesId,
      'annotations': annotations,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ProbabilityTimelineSpec &&
            other.seriesId == seriesId &&
            listEquals(other.annotations, annotations);
  }

  @override
  int get hashCode => Object.hash(type, seriesId, Object.hashAll(annotations));
}

final class OutcomeReplaySpec extends ComponentSpec {
  const OutcomeReplaySpec({required this.marketId, required this.seriesId});

  factory OutcomeReplaySpec.fromJson(Map<String, dynamic> json) {
    return OutcomeReplaySpec(
      marketId: readString(json, 'marketId'),
      seriesId: readString(json, 'seriesId'),
    );
  }

  final String marketId;
  final String seriesId;

  @override
  String get type => 'outcomeReplay';

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type,
      'marketId': marketId,
      'seriesId': seriesId,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is OutcomeReplaySpec &&
            other.marketId == marketId &&
            other.seriesId == seriesId;
  }

  @override
  int get hashCode => Object.hash(type, marketId, seriesId);
}

final class NormalizedOverlaySpec extends ComponentSpec {
  NormalizedOverlaySpec({
    required this.baseSeriesId,
    required List<String> overlayIds,
    this.normalization = 'zScore',
    List<String> annotations = const <String>[],
  }) : overlayIds = List<String>.unmodifiable(overlayIds),
       annotations = List<String>.unmodifiable(annotations);

  factory NormalizedOverlaySpec.fromJson(Map<String, dynamic> json) {
    return NormalizedOverlaySpec(
      baseSeriesId: readString(json, 'baseSeriesId'),
      overlayIds: readStringList(json, 'overlayIds'),
      normalization: readOptionalString(json, 'normalization') ?? 'zScore',
      annotations: readStringList(json, 'annotations'),
    );
  }

  final String baseSeriesId;
  final List<String> overlayIds;
  final String normalization;
  final List<String> annotations;

  @override
  String get type => 'normalizedOverlay';

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'type': type,
      'baseSeriesId': baseSeriesId,
      'overlayIds': overlayIds,
      'normalization': normalization,
      'annotations': annotations,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is NormalizedOverlaySpec &&
            other.baseSeriesId == baseSeriesId &&
            listEquals(other.overlayIds, overlayIds) &&
            other.normalization == normalization &&
            listEquals(other.annotations, annotations);
  }

  @override
  int get hashCode {
    return Object.hash(
      type,
      baseSeriesId,
      Object.hashAll(overlayIds),
      normalization,
      Object.hashAll(annotations),
    );
  }
}

final class AgentNarrativeSpec extends ComponentSpec {
  AgentNarrativeSpec({
    required this.text,
    required this.confidence,
    this.caveat,
    List<Evidence> evidence = const <Evidence>[],
  }) : evidence = List<Evidence>.unmodifiable(evidence);

  factory AgentNarrativeSpec.fromJson(Map<String, dynamic> json) {
    return AgentNarrativeSpec(
      text: readString(json, 'text'),
      confidence: confidenceFromJson(json['confidence']),
      caveat: readOptionalString(json, 'caveat'),
      evidence: readObjectList(json, 'evidence', Evidence.fromJson),
    );
  }

  final String text;
  final Confidence confidence;
  final String? caveat;
  final List<Evidence> evidence;

  @override
  String get type => 'agentNarrative';

  @override
  Map<String, dynamic> toJson() {
    return withoutNulls(<String, dynamic>{
      'type': type,
      'text': text,
      'confidence': confidenceToJson(confidence),
      'caveat': caveat,
      'evidence': [for (final item in evidence) item.toJson()],
    });
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AgentNarrativeSpec &&
            other.text == text &&
            other.confidence == confidence &&
            other.caveat == caveat &&
            listEquals(other.evidence, evidence);
  }

  @override
  int get hashCode {
    return Object.hash(
      type,
      text,
      confidence,
      caveat,
      Object.hashAll(evidence),
    );
  }
}

final class SimilarResolvedSpec extends ComponentSpec {
  SimilarResolvedSpec({required List<String> marketIds})
    : marketIds = List<String>.unmodifiable(marketIds);

  factory SimilarResolvedSpec.fromJson(Map<String, dynamic> json) {
    return SimilarResolvedSpec(marketIds: readStringList(json, 'marketIds'));
  }

  final List<String> marketIds;

  @override
  String get type => 'similarResolved';

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{'type': type, 'marketIds': marketIds};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SimilarResolvedSpec && listEquals(other.marketIds, marketIds);
  }

  @override
  int get hashCode => Object.hash(type, Object.hashAll(marketIds));
}

final class EvidenceDrawerSpec extends ComponentSpec {
  EvidenceDrawerSpec({required List<String> refs})
    : refs = List<String>.unmodifiable(refs);

  factory EvidenceDrawerSpec.fromJson(Map<String, dynamic> json) {
    return EvidenceDrawerSpec(refs: readStringList(json, 'refs'));
  }

  final List<String> refs;

  @override
  String get type => 'evidenceDrawer';

  @override
  Map<String, dynamic> toJson() {
    return <String, dynamic>{'type': type, 'refs': refs};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is EvidenceDrawerSpec && listEquals(other.refs, refs);
  }

  @override
  int get hashCode => Object.hash(type, Object.hashAll(refs));
}

final class UnknownComponentSpec extends ComponentSpec {
  UnknownComponentSpec({
    required this.type,
    required Map<String, dynamic> payload,
  }) : payload = Map<String, dynamic>.unmodifiable(payload);

  @override
  final String type;
  final Map<String, dynamic> payload;

  @override
  Map<String, dynamic> toJson() => payload;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UnknownComponentSpec &&
            other.type == type &&
            other.payload.length == payload.length &&
            other.payload.entries.every(
              (entry) => payload[entry.key] == entry.value,
            );
  }

  @override
  int get hashCode => Object.hash(type, Object.hashAll(payload.entries));
}

import '_json.dart';
import 'component_spec.dart';
import 'evidence.dart';

final class DashboardSpec {
  DashboardSpec({
    required this.dashboardTitle,
    required this.baseMarketId,
    required List<ComponentSpec> components,
    this.generatedAt,
    List<Evidence> evidence = const <Evidence>[],
  }) : components = List<ComponentSpec>.unmodifiable(components),
       evidence = List<Evidence>.unmodifiable(evidence);

  factory DashboardSpec.fromJson(Map<String, dynamic> json) {
    return DashboardSpec(
      dashboardTitle: readString(json, 'dashboardTitle'),
      baseMarketId: readString(json, 'baseMarketId'),
      generatedAt: readOptionalDateTime(json, 'generatedAt'),
      components: readObjectList(json, 'components', ComponentSpec.fromJson),
      evidence: readObjectList(json, 'evidence', Evidence.fromJson),
    );
  }

  final String dashboardTitle;
  final String baseMarketId;
  final DateTime? generatedAt;
  final List<ComponentSpec> components;
  final List<Evidence> evidence;

  Map<String, dynamic> toJson() {
    return withoutNulls(<String, dynamic>{
      'dashboardTitle': dashboardTitle,
      'baseMarketId': baseMarketId,
      'generatedAt': dateToJson(generatedAt),
      'components': [for (final component in components) component.toJson()],
      'evidence': [for (final item in evidence) item.toJson()],
    });
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DashboardSpec &&
            other.dashboardTitle == dashboardTitle &&
            other.baseMarketId == baseMarketId &&
            other.generatedAt == generatedAt &&
            listEquals(other.components, components) &&
            listEquals(other.evidence, evidence);
  }

  @override
  int get hashCode {
    return Object.hash(
      dashboardTitle,
      baseMarketId,
      generatedAt,
      Object.hashAll(components),
      Object.hashAll(evidence),
    );
  }
}

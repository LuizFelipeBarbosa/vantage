import '_json.dart';

enum Confidence { low, medium, high }

Confidence confidenceFromJson(Object? value) {
  return switch (value) {
    'low' => Confidence.low,
    'medium' => Confidence.medium,
    'high' => Confidence.high,
    _ => throw FormatException('Unknown confidence "$value".'),
  };
}

String confidenceToJson(Confidence value) {
  return switch (value) {
    Confidence.low => 'low',
    Confidence.medium => 'medium',
    Confidence.high => 'high',
  };
}

final class Evidence {
  const Evidence({
    required this.label,
    required this.ref,
    this.sourceUrl,
    this.note,
  });

  factory Evidence.fromJson(Map<String, dynamic> json) {
    return Evidence(
      label: readString(json, 'label'),
      ref: readString(json, 'ref'),
      sourceUrl: readOptionalString(json, 'sourceUrl'),
      note: readOptionalString(json, 'note'),
    );
  }

  final String label;
  final String ref;
  final String? sourceUrl;
  final String? note;

  Map<String, dynamic> toJson() {
    return withoutNulls(<String, dynamic>{
      'label': label,
      'ref': ref,
      'sourceUrl': sourceUrl,
      'note': note,
    });
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is Evidence &&
            other.label == label &&
            other.ref == ref &&
            other.sourceUrl == sourceUrl &&
            other.note == note;
  }

  @override
  int get hashCode => Object.hash(label, ref, sourceUrl, note);
}

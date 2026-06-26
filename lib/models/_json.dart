DateTime readDateTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) {
    return DateTime.parse(value);
  }
  throw FormatException('Expected "$key" to be an ISO-8601 string.');
}

DateTime? readOptionalDateTime(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is String) {
    return DateTime.parse(value);
  }
  throw FormatException('Expected "$key" to be an ISO-8601 string or null.');
}

String readString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) {
    return value;
  }
  throw FormatException('Expected "$key" to be a string.');
}

String? readOptionalString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is String) {
    return value;
  }
  throw FormatException('Expected "$key" to be a string or null.');
}

int readInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Expected "$key" to be a number.');
}

int? readOptionalInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  throw FormatException('Expected "$key" to be a number or null.');
}

double readDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is num) {
    return value.toDouble();
  }
  throw FormatException('Expected "$key" to be a number.');
}

double? readOptionalDouble(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  throw FormatException('Expected "$key" to be a number or null.');
}

bool readBool(
  Map<String, dynamic> json,
  String key, {
  bool defaultValue = false,
}) {
  final value = json[key];
  if (value == null) {
    return defaultValue;
  }
  if (value is bool) {
    return value;
  }
  throw FormatException('Expected "$key" to be a boolean.');
}

List<String> readStringList(
  Map<String, dynamic> json,
  String key, {
  List<String> defaultValue = const <String>[],
}) {
  final value = json[key];
  if (value == null) {
    return defaultValue;
  }
  if (value is List) {
    return List<String>.unmodifiable(value.map((item) => item as String));
  }
  throw FormatException('Expected "$key" to be a list of strings.');
}

List<T> readObjectList<T>(
  Map<String, dynamic> json,
  String key,
  T Function(Map<String, dynamic> json) fromJson, {
  List<T>? defaultValue,
}) {
  final value = json[key];
  if (value == null) {
    return List<T>.unmodifiable(defaultValue ?? <T>[]);
  }
  if (value is List) {
    return List<T>.unmodifiable(
      value.map((item) => fromJson(readMap(item, key))),
    );
  }
  throw FormatException('Expected "$key" to be a list of objects.');
}

Map<String, dynamic> readMap(Object? value, String key) {
  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }
  throw FormatException('Expected "$key" to be an object.');
}

Map<String, dynamic> withoutNulls(Map<String, dynamic> json) {
  return Map<String, dynamic>.fromEntries(
    json.entries.where((entry) => entry.value != null),
  );
}

String? dateToJson(DateTime? value) => value?.toUtc().toIso8601String();

bool listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i += 1) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

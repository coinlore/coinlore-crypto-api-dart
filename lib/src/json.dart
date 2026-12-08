// Internal helpers, not exported (except JsonMap).
// ignore_for_file: public_member_api_docs

// Lenient readers for JSON values. The API sends prices, volumes and supplies
// as decimal strings; counts as numbers. A missing or null field reads as null.

/// A JSON object.
typedef JsonMap = Map<String, dynamic>;

JsonMap asMap(Object? value) => value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};

List<dynamic> asList(Object? value) => value is List ? value : const <dynamic>[];

double? readDouble(Object? value) => switch (value) {
      num n => n.toDouble(),
      String s => double.tryParse(s),
      _ => null,
    };

int? readInt(Object? value) => switch (value) {
      int n => n,
      num n when n == n.roundToDouble() => n.toInt(),
      String s => int.tryParse(s),
      _ => null,
    };

String? readString(Object? value) => switch (value) {
      null => null,
      String s => s,
      num n => n.toString(),
      _ => null,
    };

bool? readBool(Object? value) => value is bool ? value : null;

DateTime? readTime(Object? value) => switch (value) {
      String s => DateTime.tryParse(s)?.toUtc(),
      int seconds => DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true),
      _ => null,
    };

List<String> readStrings(Object? value) => asList(value).map(readString).whereType<String>().toList();

Map<String, double?> readDoubleMap(Object? value) => {for (final e in asMap(value).entries) e.key: readDouble(e.value)};

List<T> readList<T>(Object? value, T Function(JsonMap) parse) => [for (final v in asList(value)) parse(asMap(v))];

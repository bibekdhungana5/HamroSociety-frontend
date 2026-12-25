/// Small helpers to read the backend's JSON safely.
typedef Json = Map<String, dynamic>;

double toMoney(dynamic value) => value == null ? 0 : (value as num).toDouble();

DateTime? toDate(dynamic value) => value == null ? null : DateTime.parse(value as String);

List<T> toList<T>(dynamic value, T Function(Json) fromJson) =>
    ((value as List?) ?? const []).map((e) => fromJson(e as Json)).toList();

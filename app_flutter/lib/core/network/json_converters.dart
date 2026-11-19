double moneyFromJson(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? 0;
}

double? moneyFromJsonNullable(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse('$value');
}

String moneyToJson(double value) => value.toStringAsFixed(2);

String? moneyToJsonNullable(double? value) => value?.toStringAsFixed(2);
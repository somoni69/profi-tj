import 'package:intl/intl.dart';

/// Деньги API приходят строками decimal ("5.00"). Внутри приложения — double.
String formatMoney(num value) => value.toStringAsFixed(2);

double? parseMoney(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  return double.tryParse(raw.trim().replaceAll(',', '.'));
}

/// Даты API — UTC (ISO 8601), показываем в локальном времени устройства.
String formatDate(DateTime date, String locale) =>
    DateFormat.yMMMd(locale == 'tg' ? 'ru' : locale).format(date.toLocal());

String formatDateTime(DateTime date, String locale) =>
    DateFormat.yMMMd(locale == 'tg' ? 'ru' : locale).add_Hm().format(date.toLocal());
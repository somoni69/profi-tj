import 'package:intl/intl.dart';

/// Деньги API приходят строками decimal ("5.00"). Внутри приложения — double.
///
/// Округление — строковое, half-up до 2 знаков: `toStringAsFixed` округляет
/// по двоичному double (2.675 → "2.67"), а кратчайшее строковое
/// представление числа хранит десятичную запись как есть ("2.675" → "2.68").
String formatMoney(num value) {
  final cents = _centsFromDecimal(value.toString());
  if (cents == null) return value.toStringAsFixed(2);
  final negative = cents < BigInt.zero;
  final digits = cents.abs().toString().padLeft(3, '0');
  final units = digits.substring(0, digits.length - 2);
  final fraction = digits.substring(digits.length - 2);
  return '${negative ? '-' : ''}$units.$fraction';
}

/// Сумма для человека: «7», «1 500», «12,50» — без копеек, когда их нет.
/// Слово «сомони» добавляют строки l10n.
String formatSomoni(num value) {
  final parts = formatMoney(value).split('.');
  // Неразрывный пробел: «1 500» не переносится посередине.
  final units = parts.first.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+$)'),
    (_) => '\u00A0',
  );
  return parts.last == '00' ? units : '$units,${parts.last}';
}

double? parseMoney(String? raw) {
  if (raw == null) return null;
  // Пробелы — разделители тысяч в пользовательском вводе ("1 500,50").
  final normalized = raw
      .trim()
      .replaceAll(RegExp(r'\s'), '')
      .replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  if (!_moneyPattern.hasMatch(normalized)) return null;
  final cents = _centsFromDecimal(normalized);
  if (cents == null) return null;
  return cents.toDouble() / 100;
}

final RegExp _moneyPattern = RegExp(r'^[+-]?(\d+(\.\d*)?|\.\d+)$');

final RegExp _decimalPattern = RegExp(
  r'^([+-]?)(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$',
);

/// Десятичная строка → центы (BigInt), округление half-up на 3-м+ знаке.
BigInt? _centsFromDecimal(String source) {
  final match = _decimalPattern.firstMatch(source);
  if (match == null) return null;
  final intPart = match.group(2) ?? '';
  final fracPart = match.group(3) ?? '';
  if (intPart.isEmpty && fracPart.isEmpty) return null;
  final exponent = int.parse(match.group(4) ?? '0');
  var digits = BigInt.parse(intPart + fracPart);
  // cents = value * 100 = digits * 10^(exponent - |frac| + 2)
  final scale = exponent - fracPart.length + 2;
  if (scale >= 0) {
    digits *= BigInt.from(10).pow(scale);
  } else {
    final divisor = BigInt.from(10).pow(-scale);
    final quotient = digits ~/ divisor;
    final remainder = digits % divisor;
    digits = remainder * BigInt.two >= divisor
        ? quotient + BigInt.one
        : quotient;
  }
  return match.group(1) == '-' ? -digits : digits;
}

/// Даты API — UTC (ISO 8601), показываем в локальном времени устройства.
String formatDate(DateTime date, String locale) {
  final local = date.toLocal();
  // intl не знает таджикскую локаль — числовой формат без локали.
  if (locale == 'tg') return DateFormat('dd.MM.yyyy').format(local);
  return DateFormat.yMMMd(locale).format(local);
}

String formatDateTime(DateTime date, String locale) {
  final local = date.toLocal();
  if (locale == 'tg') return DateFormat('dd.MM.yyyy HH:mm').format(local);
  return DateFormat.yMMMd(locale).add_Hm().format(local);
}

import 'package:flutter/services.dart';

/// Валидация и нормализация телефона Таджикистана: +992XXXXXXXXX (9 цифр).
class PhoneValidator {
  static final RegExp _full = RegExp(r'^\+992\d{9}$');

  /// Приводит ввод пользователя к формату +992XXXXXXXXX, если возможно.
  ///
  /// Номер могли вставить целиком после уже вписанного «+992 » — тогда код
  /// страны повторяется (`+992 +992…`, `+992 00992…`), лишний отбрасываем.
  /// Всё неоднозначное отклоняем: код не должен уйти на чужой номер.
  static String? normalize(String input) {
    // «+» перед чужим кодом страны: таджикский номер из него не собираем.
    if (_foreignCode.hasMatch(input)) return null;
    final digits = input.replaceAll(RegExp(r'\D'), '');
    final hasCode = input.contains('+') || digits.startsWith('00');
    // Девять цифр без кода страны — местный номер, даже если он начинается
    // с 992 (992 12 34 56). С кодом страны те же девять цифр — недописанный.
    if (!hasCode && digits.length == 9) return '+992$digits';
    final match = _withCode.firstMatch(digits);
    return match == null ? null : '+992${match.group(1)}';
  }

  static final RegExp _foreignCode = RegExp(r'\+(?!\s*(?:00)?992)');
  static final RegExp _withCode = RegExp(r'^(?:(?:00)?992)+(\d{9})$');

  static bool isValid(String phone) => _full.hasMatch(phone);

  /// «+992 90 123 45 67»: так номер сверяют глазами и читает TalkBack. Слитный
  /// он произносит одним огромным числом.
  static String pretty(String phone) {
    if (!isValid(phone)) return phone;
    final local = phone.substring(4);
    return '+992 ${local.substring(0, 2)} ${local.substring(2, 5)} '
        '${local.substring(5, 7)} ${local.substring(7)}';
  }
}

/// Поле номера: пропускает цифры, «+», пробел и дефис, а готовый номер
/// (вставка, автозаполнение, последняя цифра) показывает как
/// «+992 90 123 45 67» — видно, на какой номер уйдёт код.
class PhoneInputFormatter extends TextInputFormatter {
  static final _allowed = FilteringTextInputFormatter.allow(
    RegExp(r'[\d+\s\-]'),
  );

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final next = _allowed.formatEditUpdate(oldValue, newValue);
    // Правку в середине и удаление не трогаем: курсор прыгал бы в конец.
    if (next.text.length <= oldValue.text.length ||
        next.selection.end < next.text.length) {
      return next;
    }
    final phone = PhoneValidator.normalize(next.text);
    if (phone == null) return next;
    final text = PhoneValidator.pretty(phone);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

bool isValidOtp(String code) => RegExp(r'^\d{4}$').hasMatch(code);
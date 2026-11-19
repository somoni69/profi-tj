/// Валидация и нормализация телефона Таджикистана: +992XXXXXXXXX (9 цифр).
class PhoneValidator {
  static final RegExp _full = RegExp(r'^\+992\d{9}$');

  /// Приводит ввод пользователя к формату +992XXXXXXXXX, если возможно.
  static String? normalize(String input) {
    var digits = input.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    if (digits.startsWith('992')) digits = '+$digits';
    if (!digits.startsWith('+') && digits.length == 9) digits = '+992$digits';
    return isValid(digits) ? digits : null;
  }

  static bool isValid(String phone) => _full.hasMatch(phone);
}

bool isValidOtp(String code) => RegExp(r'^\d{4}$').hasMatch(code);
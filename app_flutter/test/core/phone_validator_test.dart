import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/utils/validators.dart';

String _type(String before, String after) => PhoneInputFormatter()
    .formatEditUpdate(
      TextEditingValue(text: before),
      TextEditingValue(
        text: after,
        selection: TextSelection.collapsed(offset: after.length),
      ),
    )
    .text;

void main() {
  group('PhoneValidator.normalize', () {
    for (final input in [
      '901234567',
      '90 123-45-67',
      '(90) 123 45 67',
      '992901234567',
      '+992901234567',
      '+992 90 123 45 67',
      '00992901234567',
      // Вставка целиком после уже вписанного «+992 ».
      '+992 992901234567',
      '+992 +992 90 123 45 67',
      '+992 00992901234567',
    ]) {
      test('«$input» → свой номер', () {
        expect(PhoneValidator.normalize(input), '+992901234567');
      });
    }

    test('местный номер, который сам начинается с 992', () {
      expect(PhoneValidator.normalize('992123456'), '+992992123456');
      expect(PhoneValidator.normalize('+992 992123456'), '+992992123456');
      expect(PhoneValidator.normalize('+992 992 992123456'), '+992992123456');
    });

    // Код не должен уйти на чужой номер, собранный из чего попало.
    for (final input in [
      '',
      '+992 ',
      '+992123456',
      '00992123456',
      '+992 90 123 45 6',
      '+992 90 123 45 678',
      '+992 +7 900 123 45 67',
      '+7 992 123 45 67',
      '+998901234567',
      '0901234567',
    ]) {
      test('«$input» отклонён', () {
        expect(PhoneValidator.normalize(input), isNull);
      });
    }
  });

  group('PhoneInputFormatter', () {
    test('вставка целиком показывает номер, на который уйдёт код', () {
      expect(_type('+992 ', '+992 +992901234567'), '+992 90 123 45 67');
      expect(_type('+992 ', '+992 00992901234567'), '+992 90 123 45 67');
      expect(_type('', '901234567'), '+992 90 123 45 67');
    });

    test('ручной набор и удаление не переписывает', () {
      expect(_type('+992 9', '+992 90'), '+992 90');
      expect(
        _type('+992 90 123 45 67', '+992 90 123 45 6'),
        '+992 90 123 45 6',
      );
    });

    test('чужой номер не подменяет', () {
      expect(_type('+992 ', '+992 +79001234567'), '+992 +79001234567');
    });
  });
}

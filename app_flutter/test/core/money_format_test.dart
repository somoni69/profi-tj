import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/utils/money.dart';

void main() {
  group('formatMoney: строковое округление half-up', () {
    test('целые и обычные суммы', () {
      expect(formatMoney(5), '5.00');
      expect(formatMoney(1500.5), '1500.50');
      expect(formatMoney(0), '0.00');
    });

    test('half-up по десятичной записи, а не по двоичному double', () {
      // (2.675).toStringAsFixed(2) == "2.67" — строковая арифметика даёт 2.68.
      expect(formatMoney(2.675), '2.68');
      expect(formatMoney(1.005), '1.01');
      expect(formatMoney(3.675), '3.68');
      expect(formatMoney(-2.675), '-2.68');
    });

    test('длинный хвост двоичного double не протекает в результат', () {
      expect(formatMoney(0.1 + 0.2), '0.30');
    });

    test('округление вниз на третьем знаке меньше 5', () {
      expect(formatMoney(2.674), '2.67');
      expect(formatMoney(2.6749), '2.67');
    });
  });

  group('parseMoney', () {
    test('запятая — десятичный разделитель, округление half-up', () {
      expect(parseMoney('2,675'), 2.68);
      expect(formatMoney(parseMoney('2,675')!), '2.68');
    });

    test('пробелы по краям и разделители тысяч', () {
      expect(parseMoney(' 15,5 '), 15.5);
      expect(parseMoney('1 500,50'), 1500.5);
    });

    test('целое без разделителя', () {
      expect(parseMoney('1500'), 1500);
    });

    test('пусто и мусор — null', () {
      expect(parseMoney(''), isNull);
      expect(parseMoney(null), isNull);
      expect(parseMoney('abc'), isNull);
      expect(parseMoney('1.2.3'), isNull);
    });
  });
}

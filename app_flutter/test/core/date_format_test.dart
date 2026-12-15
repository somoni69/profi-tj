import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:profi_tj/core/utils/money.dart';

/// API отдаёт даты в UTC (ISO 8601). Таджикистан — UTC+5: без toLocal()
/// время заказа/чата показывалось на 5 часов раньше.
void main() {
  setUpAll(() => initializeDateFormatting('ru'));

  final utc = DateTime.utc(2026, 12, 4, 9, 0);

  test('formatDateTime переводит UTC-дату API в локальное время', () {
    expect(
      formatDateTime(utc, 'ru'),
      DateFormat.yMMMd('ru').add_Hm().format(utc.toLocal()),
    );
  });

  test('formatDate переводит UTC-дату API в локальную дату', () {
    expect(formatDate(utc, 'ru'), DateFormat.yMMMd('ru').format(utc.toLocal()));
  });

  test('результат не зависит от зоны исходного DateTime', () {
    expect(formatDateTime(utc, 'ru'), formatDateTime(utc.toLocal(), 'ru'));
    expect(formatDate(utc, 'ru'), formatDate(utc.toLocal(), 'ru'));
  });

  test('таджикская локаль — числовой формат без локали (tg нет в intl)', () {
    final local = utc.toLocal();
    expect(formatDate(utc, 'tg'), DateFormat('dd.MM.yyyy').format(local));
    expect(
      formatDateTime(utc, 'tg'),
      DateFormat('dd.MM.yyyy HH:mm').format(local),
    );
    // И не русская строка: tg не подменяется ru-молчуном.
    expect(formatDateTime(utc, 'tg'), isNot(formatDateTime(utc, 'ru')));
    expect(formatDate(utc, 'tg'), isNot(formatDate(utc, 'ru')));
  });
}

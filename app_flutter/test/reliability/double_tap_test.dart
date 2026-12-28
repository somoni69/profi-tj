import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Быстрое двойное нажатие на настоящих экранах.
Future<AppDriver> _app(WidgetTester tester, {String role = 'client'}) async {
  await setupServerDependencies(FakeServer(role: role));
  return AppDriver.start(tester);
}

Future<void> _doubleTap(
  WidgetTester tester,
  Finder target, {
  Duration gap = const Duration(milliseconds: 120),
}) async {
  final position = tester.getCenter(target);
  await tester.tapAt(position);
  if (gap > Duration.zero) await tester.pump(gap);
  await tester.tapAt(position);
  await tester.pumpAndSettle();
}

/// Нажать мимо окна.
Future<void> _tapOutside(WidgetTester tester) async {
  await tester.tapAt(const Offset(180, 30));
  await tester.pumpAndSettle();
}

void main() {
  for (final gap in [Duration.zero, const Duration(milliseconds: 120)]) {
    final pace = gap == Duration.zero ? 'до первого кадра' : 'через 120 мс';

    testWidgets('«Изменить имя» дважды $pace: окно одно и остаётся', (
      tester,
    ) async {
      final app = await _app(tester);
      await app.open('/home/profile');

      await _doubleTap(
        tester,
        find.byKey(const Key('edit_name_button')),
        gap: gap,
      );
      expect(find.byKey(const Key('edit_name_field')), findsOneWidget);

      // Обычное закрытие нажатием мимо работает, и второго окна под ним нет.
      await _tapOutside(tester);
      expect(find.byKey(const Key('edit_name_field')), findsNothing);
    });

    testWidgets('фильтр ленты дважды $pace: шторка остаётся', (tester) async {
      await _app(tester, role: 'specialist');

      await _doubleTap(
        tester,
        find.byKey(const Key('feed_category_filter')),
        gap: gap,
      );
      expect(find.byKey(const Key('glass_option_0')), findsOneWidget);

      await _tapOutside(tester);
      expect(find.byKey(const Key('glass_option_0')), findsNothing);
    });

    testWidgets('шторка отклика дважды $pace: остаётся одна', (tester) async {
      await _app(tester, role: 'specialist');

      await _doubleTap(
        tester,
        find.byKey(const Key('respond_order_o-1')),
        gap: gap,
      );
      expect(find.byKey(const Key('bid_message_field')), findsOneWidget);
      await _tapOutside(tester);
      expect(find.byKey(const Key('bid_message_field')), findsNothing);
    });

    testWidgets('«Отмена» дважды $pace: экран под окном не закрывается', (
      tester,
    ) async {
      final app = await _app(tester);
      await app.open('/order/o-1');
      await app.tap(find.text(ru.chooseSpecialist));
      await tester.pumpAndSettle();

      await _doubleTap(tester, find.text(ru.back), gap: gap);
      expect(app.location, '/order/o-1');
      expect(find.text(ru.chooseSpecialist), findsOneWidget);
    });
  }

  testWidgets('выбор в фильтре дважды: заказ под списком не открывается', (
    tester,
  ) async {
    final app = await _app(tester, role: 'specialist');
    await app.tap('feed_category_filter');
    await tester.pumpAndSettle();

    // Последняя строка списка стоит над карточкой заказа.
    await _doubleTap(tester, find.byKey(const Key('glass_option_2')));
    expect(app.location, '/home/main');
    expect(find.byKey(const Key('glass_option_2')), findsNothing);
    expect(find.byKey(const Key('bid_message_field')), findsNothing);
  });

  testWidgets('календарь: второе нажатие не выбирает дату и не закрывает', (
    tester,
  ) async {
    await setupServerDependencies(
      FakeServer(),
      prefs: {'onboarding_done': true, 'order_draft': '{"step":2}'},
    );
    final app = await AppDriver.start(tester);
    await app.open('/order/create');

    await _doubleTap(tester, find.byKey(const Key('order_date_button')));
    expect(find.byType(CalendarDatePicker), findsOneWidget);

    await tester.tap(find.byKey(const Key('date_picker_confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarDatePicker), findsNothing);
    expect(find.byKey(const Key('order_date_clear')), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';

import '../helpers/harness.dart';
import 'walk.dart';

/// Подсказки там, где новый человек останавливался.
void main() {
  Future<Walk> start(WidgetTester tester, Visitor visitor) async {
    final walk = Walk(tester, (
      size: const Size(360, 740),
      scale: 1,
      theme: Brightness.light,
      locale: 'ru',
    ), (_) async {});
    await walk.start(visitor);
    return walk;
  }

  testWidgets('первое переключение в мастера: сказано, где заказы', (
    tester,
  ) async {
    final walk = await start(tester, Visitor.client);
    await walk.tab(3);
    expect(find.textContaining('Выберите «Я специалист» выше'), findsOneWidget);
    await tester.tap(find.text('Я специалист'));
    await walk.settle();
    // Сначала соцсети для знака «Проверено», подсказка — после них.
    expect(find.textContaining('Теперь вы мастер'), findsNothing);
    await walk.tap('verification_skip_button');
    expect(find.textContaining('Теперь вы мастер'), findsOneWidget);

    // Обратно и при открытии профиля мастера подсказки нет.
    await walk.waitSnackBar();
    await tester.tap(find.text('Я заказчик'));
    await walk.settle();
    expect(find.textContaining('Теперь вы мастер'), findsNothing);
    await walk.finish();
  });

  testWidgets('новый заказ: про адрес и фото сказано до отправки', (
    tester,
  ) async {
    final walk = await start(tester, Visitor.guest);
    await walk.open('/order/create?categoryId=sub-plumber');
    await walk.tap('next_step_button');
    expect(find.textContaining('Мастер увидит их, когда'), findsOneWidget);
    await walk.type('order_title_field', 'Кран');
    await walk.type('order_description_field', 'Течёт');
    await walk.tap('next_step_button');
    expect(find.textContaining('Адрес увидят все мастера'), findsOneWidget);
    await walk.finish();
  });

  testWidgets('отменённый заказ не обещает, что мастера его видят', (
    tester,
  ) async {
    final walk = await start(tester, Visitor.client);
    walk.store
      ..bids = []
      ..orders = [
        for (final order in walk.store.orders)
          order.id == 'order-201'
              ? order.copyWith(status: OrderStatus.cancelled)
              : order,
      ];
    await walk.open('/order/order-201');
    expect(find.text('На этот заказ никто не откликнулся'), findsOneWidget);
    expect(find.textContaining('Мастера уже видят'), findsNothing);
    await walk.finish();
  });

  testWidgets('без отзывов нет оценки «0.0»', (tester) async {
    await tester.pumpWidget(
      wrapWithL10n(
        const Scaffold(body: RatingRow(rating: 0, reviewsCount: 0)),
      ),
    );
    expect(find.text('Нет отзывов'), findsOneWidget);
    expect(find.text('0.0'), findsNothing);
  });
}

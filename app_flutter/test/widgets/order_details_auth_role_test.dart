import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';

import '../helpers/harness.dart';

void main() {
  tearDown(tearDownDependencies);

  testWidgets('смена роли на специалиста: кнопка отклика появляется сразу', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();

    await tester.pumpWidget(
      wrapWithL10n(const OrderDetailsPage(orderId: 'order-101')),
    );
    await tester.pumpAndSettle();

    // Клиент: откликаться нельзя — кнопки нет.
    expect(find.byKey(const Key('feed_order_bid_button')), findsNothing);

    // Роль взята из состояния сессии: экран перерисовывается сам.
    await getIt<AuthCubit>().switchRole(UserRole.specialist);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('feed_order_bid_button')), findsOneWidget);
  });

  testWidgets('после выхода из аккаунта кнопка отклика исчезает', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    await getIt<AuthCubit>().switchRole(UserRole.specialist);

    await tester.pumpWidget(
      wrapWithL10n(const OrderDetailsPage(orderId: 'order-101')),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('feed_order_bid_button')), findsOneWidget);

    await getIt<AuthCubit>().logout();
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('feed_order_bid_button')), findsNothing);
  });
}

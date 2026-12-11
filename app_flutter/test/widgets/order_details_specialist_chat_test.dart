import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';

import '../helpers/harness.dart';

/// Роутер с экраном заказа и заглушкой чата: проверяем, куда уводит нажатие.
GoRouter _router(String orderId) => GoRouter(
  initialLocation: '/order/$orderId',
  routes: [
    GoRoute(
      path: '/order/:id',
      builder: (_, state) =>
          OrderDetailsPage(orderId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/chat/:id',
      builder: (_, state) => Center(
        child: Text(
          'CHAT ${state.pathParameters['id']} '
          '${state.uri.queryParameters['title']}',
        ),
      ),
    ),
  ],
);

/// Высокий экран: весь список заказа строится без прокрутки.
void _tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets(
    'мастер видит «Написать» и попадает в чат по заказу',
    (tester) async {
      await setupDemoDependencies();
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      // Чужой заказ (clientId != user-demo) — значит зритель не владелец.
      getIt<DemoStore>().threads = [
        const ChatThread(
          id: 'chat-master',
          orderId: 'order-101',
          orderTitle: 'Починить стиральную машину Samsung',
          interlocutorId: 'client-madina',
          interlocutorName: 'Мадина',
        ),
        ...getIt<DemoStore>().threads,
      ];
      final router = _router('order-101');
      addTearDown(router.dispose);
      _tallView(tester);

      await tester.pumpWidget(wrapWithRouter(router));
      await tester.pumpAndSettle();

      final button = find.byKey(const Key('order_chat_button'));
      expect(button, findsOneWidget);
      expect(find.text('Написать'), findsOneWidget);

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(find.text('CHAT chat-master Мадина'), findsOneWidget);
    },
  );

  testWidgets(
    'нет чата по заказу — действия нет, экран цел',
    (tester) async {
      await setupDemoDependencies();
      await loginDemo();
      await getIt<AuthCubit>().switchRole(UserRole.specialist);
      final router = _router('order-101');
      addTearDown(router.dispose);
      _tallView(tester);

      await tester.pumpWidget(wrapWithRouter(router));
      await tester.pumpAndSettle();

      // Чат создаёт сервер после отклика: до этого кнопки нет вовсе,
      // а не «мёртвая» кнопка в пустоту.
      expect(find.byKey(const Key('order_chat_button')), findsNothing);
      expect(find.text('Написать'), findsNothing);
      // Остальной экран мастера на месте.
      expect(find.byKey(const ValueKey('order-content')), findsOneWidget);
      expect(find.byKey(const Key('feed_order_bid_button')), findsOneWidget);
    },
  );

  testWidgets(
    '«Написать» открывает тред по заказу, а не первый тред мастера',
    (tester) async {
      await setupDemoDependencies();
      await loginDemo();
      // Тред по другому заказу того же мастера идёт первым: по мастеру
      // открывать его нельзя — переписка должна идти по заказу.
      getIt<DemoStore>().threads = [
        const ChatThread(
          id: 'chat-other',
          orderId: 'order-202',
          orderTitle: 'Повесить люстру',
          interlocutorId: 'spec-firdavs',
          interlocutorName: 'Фирдавс Раҳимов',
        ),
        ...getIt<DemoStore>().threads,
      ];
      final router = _router('order-201');
      addTearDown(router.dispose);
      _tallView(tester);

      await tester.pumpWidget(wrapWithRouter(router));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Написать').first);
      await tester.pumpAndSettle();

      expect(find.text('CHAT chat-1 Фирдавс Раҳимов'), findsOneWidget);
      expect(find.textContaining('chat-other'), findsNothing);
    },
  );

  testWidgets(
    'владелец заказа: поведение не изменилось',
    (tester) async {
      await setupDemoDependencies();
      await loginDemo();
      final router = _router('order-201');
      addTearDown(router.dispose);
      _tallView(tester);

      await tester.pumpWidget(wrapWithRouter(router));
      await tester.pumpAndSettle();

      // Кнопки мастера у владельца нет — он пишет из карточки отклика.
      expect(find.byKey(const Key('order_chat_button')), findsNothing);
      expect(find.byKey(const Key('choose_bid_bid-301')), findsOneWidget);

      await tester.tap(find.text('Написать').first);
      await tester.pumpAndSettle();

      expect(find.text('CHAT chat-1 Фирдавс Раҳимов'), findsOneWidget);
    },
  );
}

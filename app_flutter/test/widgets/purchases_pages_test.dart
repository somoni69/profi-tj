import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/router/navigation.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/purchases/domain/entities.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';

import '../helpers/harness.dart';
import '../support/demo/demo_purchases_repository.dart';
import '../support/demo/demo_store.dart';

class _Purchases extends DemoPurchasesRepository {
  _Purchases(super.store);

  int requests = 0;
  Failure? requestFailure;
  Completer<void>? gate;

  @override
  Future<Purchase> request({
    required PurchaseKind kind,
    String? planCode,
    String? specialistId,
    String? comment,
  }) async {
    requests++;
    await gate?.future;
    if (requestFailure case final failure?) throw failure;
    return super.request(
      kind: kind,
      planCode: planCode,
      specialistId: specialistId,
      comment: comment,
    );
  }
}

void main() {
  late _Purchases purchases;
  tearDown(tearDownDependencies);

  DemoStore store() => getIt<DemoStore>();

  Future<GoRouter> pump(WidgetTester tester, {UserRole? role}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    addTearDown(tester.view.reset);
    await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
    await loginDemo();
    if (role != null) await getIt<AuthCubit>().switchRole(role);
    getIt.unregister<PurchasesRepository>();
    getIt.registerSingleton<PurchasesRepository>(
      purchases = _Purchases(store()),
    );
    final router = buildRouter(getIt<AuthCubit>(), getIt<SettingsCubit>());
    addTearDown(router.dispose);
    await tester.pumpWidget(wrapWithRouter(router));
    await tester.pumpAndSettle();
    return router;
  }

  group('Оплата чата', () {
    final pay = find.byKey(const Key('chat_payment_button'));

    Purchase chat(PurchaseStatus status, {String? reason}) => Purchase(
      id: 'p-1',
      kind: PurchaseKind.chat,
      status: status,
      specialistId: store().specialists.first.card.id,
      amount: 5,
      rejectReason: reason,
    );

    Future<GoRouter> open(WidgetTester tester) async {
      final router = await pump(tester);
      unawaited(
        router.push('/chat-payment/${store().specialists.first.card.id}'),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('двойное нажатие — одна заявка; после подтверждения '
        'обновление открывает чат', (tester) async {
      final router = await open(tester);
      purchases.gate = Completer<void>();
      await tester.tap(pay);
      await tester.tap(pay);
      await tester.pump();
      purchases.gate!.complete();
      await tester.pumpAndSettle();
      expect(purchases.requests, 1);
      expect(find.text('Переведите 5 сомони'), findsOneWidget);
      expect(pay, findsNothing);

      // Перевод подтвердили, пока клиент ждёт на этом экране.
      store().purchases = [chat(PurchaseStatus.paid)];
      await tester.drag(
        find.byKey(const Key('chat_payment_pending')),
        const Offset(0, 400),
      );
      await tester.pumpAndSettle();
      expect(pay, findsNothing);
      await tester.tap(find.byKey(const Key('chat_payment_open_chat')));
      await tester.pumpAndSettle();
      expect(currentLocation(router), startsWith('/chat/'));
    });

    testWidgets('отклонённая оплата: причина видна, можно оплатить снова', (
      tester,
    ) async {
      final router = await pump(tester);
      store().purchases = [
        chat(PurchaseStatus.rejected, reason: 'Перевод не пришёл'),
      ];
      unawaited(
        router.push('/chat-payment/${store().specialists.first.card.id}'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Перевод не пришёл'), findsOneWidget);
      expect(pay, findsOneWidget);
    });
  });

  group('Пакеты', () {
    testWidgets('после покупки — сумма перевода; вторая заявка — без суммы', (
      tester,
    ) async {
      final router = await pump(tester, role: UserRole.specialist);
      router.go('/home/third');
      await tester.pumpAndSettle();
      const one = Purchase(
        id: 'r-1',
        kind: PurchaseKind.responses,
        status: PurchaseStatus.pending,
        planCode: 'usto',
        amount: 100,
      );
      const two = Purchase(
        id: 'r-2',
        kind: PurchaseKind.responses,
        status: PurchaseStatus.pending,
        planCode: 'usto_pro',
        amount: 250,
      );
      Future<void> show(List<Purchase> items) async {
        store().purchases = items;
        router.go('/home/main');
        await tester.pumpAndSettle();
        router.go('/home/third');
        await tester.pumpAndSettle();
      }

      await show([one]);
      expect(find.text('Переведите 100 сомони'), findsOneWidget);
      await show([two, one]);
      expect(find.text('Переведите деньги по реквизитам'), findsOneWidget);
    });

    testWidgets('анкета не одобрена: отказ сервера показан, кнопка жива', (
      tester,
    ) async {
      final router = await pump(tester, role: UserRole.specialist);
      router.go('/home/third');
      await tester.pumpAndSettle();
      purchases.requestFailure = const ValidationFailure(
        errors: {
          'plan_code': ['Пакет можно купить после одобрения анкеты.'],
        },
      );
      final buy = find.byKey(const Key('buy_plan_usto'));
      await tester.ensureVisible(buy);
      await tester.tap(buy);
      await tester.pumpAndSettle();
      expect(
        find.text('Пакет можно купить после одобрения анкеты.'),
        findsOneWidget,
      );
      expect(tester.widget<FilledButton>(buy).onPressed, isNotNull);
    });
  });
}

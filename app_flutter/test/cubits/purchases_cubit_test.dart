import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/purchases/domain/entities.dart';
import 'package:profi_tj/features/purchases/domain/purchases_repository.dart';
import 'package:profi_tj/features/purchases/presentation/cubit/purchases_cubit.dart';

const _prices = PriceList(chatPrice: 5, plans: [], paymentsEnabled: true);

class _Repository implements PurchasesRepository {
  Failure? failure;
  Completer<Purchase>? gate;
  int requests = 0;
  int left = 3;
  bool enabled = true;

  @override
  Future<PriceList> prices() async => enabled
      ? _prices
      : const PriceList(chatPrice: 5, plans: [], paymentsEnabled: false);

  @override
  Future<PurchaseOverview> overview() async {
    if (failure != null) throw failure!;
    return PurchaseOverview(responsesLeft: left);
  }

  @override
  Future<Purchase> request({
    required PurchaseKind kind,
    String? planCode,
    String? specialistId,
    String? comment,
  }) async {
    requests++;
    if (failure != null) throw failure!;
    if (!enabled) throw const ServerFailure(statusCode: 503);
    if (gate != null) return gate!.future;
    return Purchase(id: 'p-1', kind: kind, status: PurchaseStatus.pending);
  }
}

void main() {
  test('загружает цены и остаток', () async {
    final cubit = PurchasesCubit(_Repository());
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.prices, _prices);
    expect(cubit.state.overview!.responsesLeft, 3);
  });

  test('сбой первой загрузки — экран ошибки, сбой обновления — сообщение', () async {
    final repo = _Repository()..failure = const NetworkFailure();
    final cubit = PurchasesCubit(repo);
    addTearDown(cubit.close);
    await cubit.load();
    expect(cubit.state.error, isA<NetworkFailure>());

    repo.failure = null;
    await cubit.load();
    repo.failure = const NetworkFailure();
    await cubit.load();
    expect(cubit.state.error, isNull);
    expect(cubit.state.actionError, isA<NetworkFailure>());
    expect(cubit.state.ready, isTrue);
  });

  test('503 на заявку: узнаём, что оплату выключили', () async {
    final repo = _Repository();
    final cubit = PurchasesCubit(repo);
    addTearDown(cubit.close);
    await cubit.load();
    repo.enabled = false;
    final failures = <Failure>[];
    cubit.stream.listen((state) => failures.addAll([?state.actionError]));
    expect(await cubit.request(kind: PurchaseKind.chat), isFalse);
    expect(failures, [isA<ServerFailure>()]);
    expect(cubit.state.prices!.paymentsEnabled, isFalse);
    expect(cubit.state.busy, isFalse);
  });

  test('второй тап по покупке не уходит вторым запросом', () async {
    final repo = _Repository()..gate = Completer<Purchase>();
    final cubit = PurchasesCubit(repo);
    addTearDown(cubit.close);
    await cubit.load();
    final first = cubit.request(kind: PurchaseKind.responses, planCode: 'usto');
    expect(
      await cubit.request(kind: PurchaseKind.responses, planCode: 'usto'),
      isFalse,
    );
    repo.gate!.complete(
      const Purchase(
        id: 'p-1',
        kind: PurchaseKind.responses,
        status: PurchaseStatus.pending,
      ),
    );
    expect(await first, isTrue);
    expect(repo.requests, 1);
  });

  test('заявка принята, обновление сорвалось: заявка всё равно видна', () async {
    final repo = _Repository()..gate = Completer<Purchase>();
    final cubit = PurchasesCubit(repo);
    addTearDown(cubit.close);
    await cubit.load();
    final request = cubit.request(
      kind: PurchaseKind.chat,
      specialistId: 's-1',
    );
    repo.failure = const NetworkFailure();
    repo.gate!.complete(
      const Purchase(
        id: 'p-1',
        kind: PurchaseKind.chat,
        status: PurchaseStatus.pending,
        specialistId: 's-1',
      ),
    );
    expect(await request, isTrue);
    expect(
      cubit.state.overview!.chatWith('s-1')!.status,
      PurchaseStatus.pending,
    );
    expect(cubit.state.actionError, isA<NetworkFailure>());
  });
}

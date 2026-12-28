import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/feed_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/my_bids_cubit.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/profile_edit_cubit.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';
import 'package:profi_tj/features/verification/presentation/cubit/verification_cubit.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/cubit/wallet_cubit.dart';

import '../helpers/fake_http.dart';

class _Orders extends Mock implements OrdersRepository {}

class _Catalog extends Mock implements CatalogRepository {}

class _Wallet extends Mock implements WalletRepository {}

class _Specialists extends Mock implements SpecialistRepository {}

class _Verification extends Mock implements VerificationRepository {}

final _date = DateTime(2026, 12, 20);

Order _order(String id) => Order(
  id: id,
  title: id,
  description: '',
  categoryId: 'sub',
  createdAt: _date,
);

Bid _bid(String id) =>
    Bid(id: id, orderId: 'order-$id', message: '', createdAt: _date);

WalletTransaction _tx(String id) => WalletTransaction(
  id: id,
  type: TransactionType.bidCharge,
  amount: -5,
  balanceType: 'real',
  balanceAfter: 0,
  createdAt: _date,
);

void main() {
  group('Страницы сдвинулись: повтор с прошлой страницы не показываем', () {
    test('лента', () async {
      final repo = _Orders();
      final catalog = _Catalog();
      when(catalog.categories).thenAnswer((_) async => const []);
      when(catalog.cities).thenAnswer((_) async => const []);
      when(() => repo.feed()).thenAnswer(
        (_) async => Page(items: [_order('1'), _order('2')], hasMore: true),
      );
      when(() => repo.feed(page: 2)).thenAnswer(
        (_) async => Page(items: [_order('2'), _order('3')], currentPage: 2),
      );
      final cubit = FeedCubit(repo, catalog);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.loadMore();
      expect(cubit.state.orders.map((o) => o.id), ['1', '2', '3']);

      // Прочитанное дальше первой страницы возвращение на вкладку не режет.
      await cubit.refreshOnReturn();
      expect(cubit.state.orders, hasLength(3));
    });

    test('мои отклики', () async {
      final repo = _Orders();
      when(() => repo.myBids()).thenAnswer(
        (_) async => Page(items: [_bid('1'), _bid('2')], hasMore: true),
      );
      when(() => repo.myBids(page: 2)).thenAnswer(
        (_) async => Page(items: [_bid('2'), _bid('3')], currentPage: 2),
      );
      final cubit = MyBidsCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.loadMore();
      expect(cubit.state.bids.map((b) => b.id), ['1', '2', '3']);

      await cubit.refreshOnReturn();
      expect(cubit.state.bids, hasLength(3));
      // Новый отклик важнее прокрутки.
      await cubit.refreshOnReturn(force: true);
      expect(cubit.state.bids, hasLength(2));
    });

    test('история кошелька', () async {
      final repo = _Wallet();
      when(() => repo.wallet()).thenAnswer(
        (_) async => Wallet(
          balance: 0,
          bonusBalance: 0,
          transactions: [_tx('1'), _tx('2')],
          transactionsHasMore: true,
        ),
      );
      when(() => repo.wallet(page: 2)).thenAnswer(
        (_) async => Wallet(
          balance: 0,
          bonusBalance: 0,
          transactions: [_tx('2'), _tx('3')],
          transactionsCurrentPage: 2,
        ),
      );
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.loadMoreTransactions();
      expect(cubit.state.wallet!.transactions.map((t) => t.id), [
        '1',
        '2',
        '3',
      ]);
    });
  });

  group('Цена отклика', () {
    late DateTime now;
    late double leadPrice;
    late bool catalogDown;
    late RemoteOrdersRepository repo;

    setUp(() {
      now = _date;
      leadPrice = 5;
      catalogDown = false;
      final catalog = _Catalog();
      when(catalog.categories).thenAnswer((_) async {
        if (catalogDown) throw const NetworkFailure();
        return [
          Category(
            id: 'sub',
            slug: 'sub',
            nameRu: 'Краны',
            nameTg: 'Кранҳо',
            leadPrice: leadPrice,
          ),
        ];
      });
      repo = RemoteOrdersRepository(
        fakeApi(
          FakeAdapter(
            (_) async => jsonResponse(200, {
              'data': {
                'id': 'order-1',
                'category': {'id': 'sub', 'name_ru': '', 'name_tg': ''},
              },
            }),
          ),
        ),
        catalog,
        null,
        () => now,
      );
    });

    test('через десять минут перечитывается из каталога', () async {
      expect((await repo.byId('order-1')).categoryLeadPrice, 5);
      leadPrice = 8;
      now = now.add(const Duration(minutes: 9));
      expect((await repo.byId('order-1')).categoryLeadPrice, 5);
      now = now.add(const Duration(minutes: 2));
      expect((await repo.byId('order-1')).categoryLeadPrice, 8);
    });

    test('сбой обновления цен не прячет заказ', () async {
      await repo.byId('order-1');
      catalogDown = true;
      now = now.add(const Duration(hours: 1));
      expect((await repo.byId('order-1')).categoryLeadPrice, 5);
    });
  });

  group('Проверка паспорта', () {
    late _Verification repo;
    late VerificationCubit cubit;

    void answerSubmit(Future<VerificationInfo> Function() answer) => when(
      () => repo.submit(
        passportPhotoPath: any(named: 'passportPhotoPath'),
        selfiePhotoPath: any(named: 'selfiePhotoPath'),
      ),
    ).thenAnswer((_) => answer());

    setUp(() {
      repo = _Verification();
      cubit = VerificationCubit(repo)
        ..setPassport('/tmp/нет-такого-паспорта.jpg')
        ..setSelfie('/tmp/нет-такого-селфи.jpg');
      addTearDown(cubit.close);
    });

    test('файлы стёрты системой — просим новые, а не крутим вечно', () async {
      answerSubmit(() async => throw const PathNotFoundException('x', OSError()));
      await cubit.submit();
      expect(cubit.state.submitting, isFalse);
      expect(cubit.state.photosLost, isTrue);
      expect(cubit.state.canSubmit, isFalse);
    });

    test('первая отправка дошла, ответ потерялся: показываем статус', () async {
      answerSubmit(
        () async => throw const ValidationFailure(
          errors: {
            'passport': ['Документы уже на проверке.'],
          },
        ),
      );
      when(repo.status).thenAnswer(
        (_) async => const VerificationInfo(status: VerificationStatus.pending),
      );
      await cubit.submit();
      expect(cubit.state.info.status, VerificationStatus.pending);
      expect(cubit.state.submitting, isFalse);
    });

    test('после отправки пути стёртых фото забыты', () async {
      answerSubmit(
        () async => const VerificationInfo(status: VerificationStatus.pending),
      );
      await cubit.submit();
      expect(cubit.state.submitted, isTrue);
      expect(cubit.state.canSubmit, isFalse);
    });

    test('обрыв связи: выбранные фото остаются для повтора', () async {
      answerSubmit(() async => throw const NetworkFailure());
      await cubit.submit();
      expect(cubit.state.error, isA<NetworkFailure>());
      expect(cubit.state.canSubmit, isTrue);
    });
  });

  group('Анкета', () {
    late _Specialists repo;
    late ProfileEditCubit cubit;
    const photo = PortfolioPhoto(id: 'p1', url: 'u1');
    const service = ServiceItem(id: 's1', categoryId: 'c1', priceFrom: 50);

    SpecialistProfile profile({
      List<PortfolioPhoto> portfolio = const [],
      List<ServiceItem> services = const [],
    }) => SpecialistProfile(
      card: SpecialistCard(id: 'me', name: 'Усто', services: services),
      portfolio: portfolio,
    );

    Future<void> load(SpecialistProfile value) async {
      final catalog = _Catalog();
      when(catalog.categories).thenAnswer((_) async => const []);
      when(catalog.cities).thenAnswer((_) async => const []);
      repo = _Specialists();
      when(repo.myProfile).thenAnswer((_) async => value);
      cubit = ProfileEditCubit(repo, catalog);
      addTearDown(cubit.close);
      await cubit.load();
    }

    Future<Failure?> addService() => cubit.addService(
      categoryId: 'c1',
      priceFrom: 50,
      priceUnit: 'project',
    );

    void answerAddService(Future<ServiceItem> Function() answer) => when(
      () => repo.addService(
        categoryId: any(named: 'categoryId'),
        priceFrom: any(named: 'priceFrom'),
        priceUnit: any(named: 'priceUnit'),
      ),
    ).thenAnswer((_) => answer());

    test('услуга добавлена, даже если связь пропала сразу после', () async {
      await load(profile());
      answerAddService(() async => service);
      when(repo.myProfile).thenThrow(const NetworkFailure());
      expect(await addService(), isNull);
      expect(cubit.state.profile!.card.services, [service]);
      expect(cubit.state.error, isNull);
    });

    test('ответ потерялся, но услуга на сервере есть — это успех', () async {
      await load(profile());
      answerAddService(() async => throw const NetworkFailure());
      when(repo.myProfile).thenAnswer(
        (_) async => profile(services: const [service]),
      );
      expect(await addService(), isNull);
      expect(cubit.state.profile!.card.services, [service]);
    });

    test('фото: ответ потерялся, но снимок дошёл — без ошибки', () async {
      await load(profile());
      when(() => repo.addPortfolio(any())).thenThrow(const NetworkFailure());
      when(repo.myProfile).thenAnswer(
        (_) async => profile(portfolio: const [photo]),
      );
      await cubit.addPortfolio(['a.jpg']);
      expect(cubit.state.profile!.portfolio, [photo]);
      expect(cubit.state.error, isNull);
      expect(cubit.state.uploadingPhoto, isFalse);
    });

    test('фото: второе нажатие во время загрузки не уходит', () async {
      await load(profile());
      final gate = Completer<List<PortfolioPhoto>>();
      when(() => repo.addPortfolio(any())).thenAnswer((_) => gate.future);
      final first = cubit.addPortfolioFrom(() async => 'a.jpg');
      await pumpEventQueue();
      expect(cubit.state.uploadingPhoto, isTrue);
      await cubit.addPortfolioFrom(() async => 'b.jpg');
      gate.complete(const [photo]);
      await first;
      verify(() => repo.addPortfolio(any())).called(1);
      expect(cubit.state.uploadingPhoto, isFalse);
      expect(cubit.state.profile!.portfolio, [photo]);
    });

    test('фото: от выбора отказались — занятость снята', () async {
      await load(profile());
      await cubit.addPortfolioFrom(() async => null);
      expect(cubit.state.uploadingPhoto, isFalse);
      verifyNever(() => repo.addPortfolio(any()));
    });

    test('удаление: двойное нажатие — один запрос, 404 — уже удалено',
        () async {
      await load(profile(services: const [service]));
      final gate = Completer<void>();
      when(() => repo.removeService('s1')).thenAnswer((_) => gate.future);
      final first = cubit.removeService('s1');
      await cubit.removeService('s1');
      gate.completeError(const NotFoundFailure());
      await first;
      verify(() => repo.removeService('s1')).called(1);
      expect(cubit.state.profile!.card.services, isEmpty);
      expect(cubit.state.error, isNull);
    });
  });
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/feed_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/my_bids_cubit.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/profile_edit_cubit.dart';

class _Orders extends Mock implements OrdersRepository {}

class _Catalog extends Mock implements CatalogRepository {}

class _Specialists extends Mock implements SpecialistRepository {}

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

    test('правка отклонённой анкеты показывает новый статус', () async {
      await load(profile().copyWith(approval: ApprovalStatus.declined));
      answerAddService(() async => service);
      when(repo.myProfile).thenAnswer(
        (_) async => profile(
          services: const [service],
        ).copyWith(approval: ApprovalStatus.pending),
      );
      await addService();
      await pumpEventQueue();
      expect(cubit.state.profile!.approval, ApprovalStatus.pending);

      // На проверке перечитывать нечего.
      clearInteractions(repo);
      await addService();
      await pumpEventQueue();
      verifyNever(repo.myProfile);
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

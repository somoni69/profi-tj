import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/feed_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/my_bids_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/my_orders_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_details_cubit.dart';

import '../helpers/harness.dart';

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  group('Мои заказы (demo)', () {
    test('guest не видит список (Unauthorized)', () async {
      final cubit = MyOrdersCubit(getIt<OrdersRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.error, isNotNull);
    });

    test('клиент видит свои заказы 201/202', () async {
      await loginDemo();
      final cubit = MyOrdersCubit(getIt<OrdersRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      final ids = cubit.state.orders.map((o) => o.id).toSet();
      expect(ids, containsAll(['order-201', 'order-202']));
      expect(cubit.state.orders.every((o) => o.clientId == 'user-demo'), isTrue);
    });
  });

  group('Детали заказа: выбор мастера / отмена / завершение', () {
    test('choose: заказ in_progress, остальные отклики rejected', () async {
      await loginDemo();
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.bids.length, 2);

      final ok = await cubit.choose('bid-301');
      expect(ok, isTrue);
      expect(cubit.state.order!.status, OrderStatus.inProgress);
      expect(cubit.state.order!.chosenSpecialistId, 'spec-firdavs');
      final statuses = {for (final b in cubit.state.bids) b.id: b.status};
      expect(statuses['bid-301'], BidStatus.accepted);
      expect(statuses['bid-302'], BidStatus.rejected);
    });

    test('cancel опубликованного заказа возвращает оплату откликов', () async {
      await loginDemo();
      final store = getIt<DemoStore>();
      final bonusBefore = store.bonusBalance;
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
      addTearDown(cubit.close);
      await cubit.load();

      final ok = await cubit.cancel();
      expect(ok, isTrue);
      expect(cubit.state.order!.status, OrderStatus.cancelled);
      // bid-301/302 оплачены ДРУГИМИ мастерами (spec-firdavs/spec-safarali):
      // возврат не должен кредитовать кошелёк текущего пользователя (user-demo).
      expect(store.bonusBalance, bonusBefore);
      expect(
        cubit.state.bids.every((b) => b.status == BidStatus.refunded),
        isTrue,
      );
    });

    test('complete + отзыв обновляют рейтинг мастера', () async {
      await loginDemo();
      final store = getIt<DemoStore>();
      final before = store.specialists
          .firstWhere((s) => s.card.id == 'spec-safarali')
          .card;
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-202');
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.order!.status, OrderStatus.inProgress);

      expect(await cubit.complete(), isTrue);
      expect(cubit.state.order!.status, OrderStatus.completed);
      expect(await cubit.leaveReview(5, 'Отличный мастер'), isTrue);

      final after = store.specialists
          .firstWhere((s) => s.card.id == 'spec-safarali')
          .card;
      expect(after.reviewsCount, before.reviewsCount + 1);
      expect(after.completedOrdersCount, before.completedOrdersCount + 1);
    });
  });

  group('Обмен контактами', () {
    test('openContact: статус contacts_exchanged, телефон мастера раскрыт', () async {
      await loginDemo();
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
      addTearDown(cubit.close);
      await cubit.load();
      expect(
        cubit.state.bids.firstWhere((b) => b.id == 'bid-301').specialistPhone,
        isNull,
      );

      final ok = await cubit.openContact('bid-301');
      expect(ok, isTrue);
      final bid = cubit.state.bids.firstWhere((b) => b.id == 'bid-301');
      expect(bid.status, BidStatus.contactsExchanged);
      expect(bid.specialistPhone, startsWith('+992'));
      expect(cubit.state.order!.clientPhone, '+992901234567');
    });

    test('openContact идемпотентен', () async {
      await loginDemo();
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.openContact('bid-301');
      final phone =
          cubit.state.bids.firstWhere((b) => b.id == 'bid-301').specialistPhone;

      await cubit.openContact('bid-301');
      final bid = cubit.state.bids.firstWhere((b) => b.id == 'bid-301');
      expect(bid.specialistPhone, phone);
      expect(bid.status, BidStatus.contactsExchanged);
    });

    test('choose раскрывает телефон принятого мастера', () async {
      await loginDemo();
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.choose('bid-301');
      final accepted = cubit.state.bids.firstWhere((b) => b.id == 'bid-301');
      expect(accepted.status, BidStatus.accepted);
      expect(accepted.specialistPhone, isNotNull);
    });

    test('цена открытия контактов приходит из каталога', () async {
      await loginDemo();
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-201');
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.order!.categoryContactOpenPrice, 10);
    });

    test('принятый demo-отклик сразу с телефоном (order-202)', () async {
      await loginDemo();
      final cubit = OrderDetailsCubit(getIt<OrdersRepository>(), 'order-202');
      addTearDown(cubit.close);
      await cubit.load();
      final bid = cubit.state.bids.firstWhere((b) => b.id == 'bid-303');
      expect(bid.status, BidStatus.accepted);
      expect(bid.specialistPhone, isNotNull);
    });
  });

  group('Лента специалиста', () {
    test('не содержит собственные заказы клиента', () async {
      await loginDemo();
      final cubit = FeedCubit(
        getIt<OrdersRepository>(),
        getIt<CatalogRepository>(),
      );
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.orders, isNotEmpty);
      expect(cubit.state.orders.any((o) => o.clientId == 'user-demo'), isFalse);
      expect(
        cubit.state.orders.every((o) => o.status == OrderStatus.published),
        isTrue,
      );
    });

    test('фильтр по категории сужает ленту', () async {
      await loginDemo();
      final cubit = FeedCubit(
        getIt<OrdersRepository>(),
        getIt<CatalogRepository>(),
      );
      addTearDown(cubit.close);
      await cubit.load();
      final all = cubit.state.orders.length;

      await cubit.applyFilters(categoryId: 'cat-cleaning');
      expect(cubit.state.orders.length, lessThan(all));
      expect(
        cubit.state.orders.every((o) =>
            o.categoryId == 'sub-apartment-cleaning' ||
            o.categoryId == 'sub-general-cleaning' ||
            o.categoryId == 'sub-windows' ||
            o.categoryId == 'sub-furniture-cleaning'),
        isTrue,
      );
    });

    test('фильтр по городу и сброс района при смене города', () async {
      await loginDemo();
      final cubit = FeedCubit(
        getIt<OrdersRepository>(),
        getIt<CatalogRepository>(),
      );
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.applyFilters(cityId: 'city-dushanbe', districtId: 'dist-sino');
      expect(
        cubit.state.orders.every((o) => o.districtId == 'dist-sino'),
        isTrue,
      );
      await cubit.applyFilters(cityId: 'city-khujand');
      expect(cubit.state.districtId, isNull);
    });
  });

  group('Мои отклики', () {
    test('содержат статусы, включая refunded', () async {
      await loginDemo();
      final cubit = MyBidsCubit(getIt<OrdersRepository>());
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.bids, isNotEmpty);
      expect(
        cubit.state.bids.any((b) => b.status == BidStatus.refunded),
        isTrue,
      );
    });
  });
}
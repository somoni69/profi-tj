import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/bid_cubit.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/cubit/wallet_cubit.dart';

/// Репозиторий-заглушка: записывает ключи идемпотентности и по флагу
/// падает (сбой сети — как после обрыва связи).
class _RecordingOrdersRepository implements OrdersRepository {
  bool failBid = false;
  bool failOpenContact = false;
  bool failById = false;

  final List<String> bidKeys = [];
  final List<String> contactKeys = [];

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) async {
    bidKeys.add(idempotencyKey);
    if (failBid) throw const NetworkFailure();
    return Bid(
      id: 'bid-1',
      orderId: orderId,
      message: message,
      createdAt: DateTime(2026, 1, 1),
    );
  }

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) async {
    contactKeys.add(idempotencyKey);
    if (failOpenContact) throw const NetworkFailure();
    return Bid(
      id: bidId,
      orderId: orderId,
      message: 'ok',
      createdAt: DateTime(2026, 1, 1),
    );
  }

  @override
  Future<Order> byId(String orderId) async {
    if (failById) throw const NetworkFailure();
    return Order(
      id: orderId,
      title: 'Течёт кран',
      description: 'Кран течёт',
      categoryId: 'cat-1',
      createdAt: DateTime(2026, 1, 1),
      clientId: 'user-demo',
    );
  }

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async =>
      const Page(items: []);

  @override
  Future<int> markBidsViewed(String orderId) async => 0;

  @override
  Future<Order> create({
    required String categoryId,
    required String cityId,
    String? districtId,
    required String title,
    required String description,
    double? budget,
    String? addressText,
    DateTime? desiredDate,
    required Urgency urgency,
    List<String> photoPaths = const [],
  }) => throw UnimplementedError();

  @override
  Future<Page<Order>> myOrders({int page = 1}) => throw UnimplementedError();

  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) => throw UnimplementedError();

  @override
  Future<Page<Bid>> myBids({int page = 1}) => throw UnimplementedError();

  @override
  Future<Order> choose(String orderId, String bidId) =>
      throw UnimplementedError();

  @override
  Future<Order> complete(String orderId) => throw UnimplementedError();

  @override
  Future<Order> cancel(String orderId) => throw UnimplementedError();

  @override
  Future<void> leaveReview(
    String orderId, {
    required int rating,
    String? comment,
  }) => throw UnimplementedError();
}

/// Заказ для отклика: тестовый, без списания.
final _order = Order(
  id: 'order-1',
  title: 'Течёт кран',
  description: 'Кран течёт',
  categoryId: 'cat-1',
  createdAt: DateTime(2026, 1, 1),
);

/// Кошелёк-заглушка: записывает ключи пополнения и по флагу падает.
class _RecordingWalletRepository implements WalletRepository {
  bool failTopup = false;

  final List<String> topupKeys = [];

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) async {
    topupKeys.add(idempotencyKey);
    if (failTopup) throw const NetworkFailure();
    return TopupInvoice(invoiceId: 'inv-1', checkoutUrl: null, amount: amount);
  }

  @override
  Future<Wallet> wallet({int page = 1}) async =>
      const Wallet(balance: 0, bonusBalance: 0);
}

void main() {
  group('BidCubit: ключ идемпотентности', () {
    test('повтор после сбоя уходит с тем же ключом', () async {
      final repo = _RecordingOrdersRepository()..failBid = true;
      final cubit = BidCubit(repo, _order);
      addTearDown(cubit.close);
      cubit.update(message: 'Приеду сегодня', priceInput: '120');

      await cubit.submit();
      expect(cubit.state.error, isA<NetworkFailure>());

      await cubit.submit();
      expect(repo.bidKeys, hasLength(2));
      // Тот же отклик — тот же ключ: сервер не спишет цену дважды.
      expect(repo.bidKeys.last, repo.bidKeys.first);
    });

    test('другая цена или текст — новый ключ', () async {
      final repo = _RecordingOrdersRepository();
      final cubit = BidCubit(repo, _order);
      addTearDown(cubit.close);

      cubit.update(message: 'Приеду сегодня', priceInput: '120');
      await cubit.submit();
      cubit.update(message: 'Приеду завтра', priceInput: '120');
      await cubit.submit();

      expect(repo.bidKeys, hasLength(2));
      expect(repo.bidKeys.last, isNot(repo.bidKeys.first));
    });

    test('после успеха следующий отклик получает новый ключ', () async {
      final repo = _RecordingOrdersRepository();
      final cubit = BidCubit(repo, _order);
      addTearDown(cubit.close);

      cubit.update(message: 'Приеду сегодня', priceInput: '120');
      await cubit.submit();
      expect(cubit.state.sentBid, isNotNull);

      cubit.update(message: 'Приеду сегодня', priceInput: '120');
      await cubit.submit();

      expect(repo.bidKeys, hasLength(2));
      expect(repo.bidKeys.last, isNot(repo.bidKeys.first));
    });
  });

  group('WalletCubit: ключ идемпотентности', () {
    test('повтор после сбоя уходит с тем же ключом', () async {
      final repo = _RecordingWalletRepository()..failTopup = true;
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);

      await cubit.topup(50, 'smartpay');
      expect(cubit.state.error, isA<NetworkFailure>());

      await cubit.topup(50, 'smartpay');
      expect(repo.topupKeys, hasLength(2));
      expect(repo.topupKeys.last, repo.topupKeys.first);
    });

    test('другая сумма или провайдер — новый ключ', () async {
      final repo = _RecordingWalletRepository();
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);

      await cubit.topup(50, 'smartpay');
      await cubit.topup(70, 'smartpay');
      await cubit.topup(50, 'alif');

      expect(repo.topupKeys, hasLength(3));
      expect(repo.topupKeys[1], isNot(repo.topupKeys[0]));
      expect(repo.topupKeys[2], isNot(repo.topupKeys[0]));
      expect(repo.topupKeys[2], isNot(repo.topupKeys[1]));
    });

    test('после успеха следующее пополнение получает новый ключ', () async {
      final repo = _RecordingWalletRepository();
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);

      await cubit.topup(50, 'smartpay');
      await cubit.topup(50, 'smartpay');

      expect(repo.topupKeys, hasLength(2));
      expect(repo.topupKeys.last, isNot(repo.topupKeys.first));
    });
  });

  group('OrderDetailsCubit: ключ открытия контактов', () {
    test('повтор после сбоя уходит с тем же ключом', () async {
      final repo = _RecordingOrdersRepository()..failOpenContact = true;
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      expect(await cubit.openContact('bid-1'), isFalse);
      expect(await cubit.openContact('bid-1'), isFalse);

      expect(repo.contactKeys, hasLength(2));
      expect(repo.contactKeys.last, repo.contactKeys.first);
    });

    test('после успеха следующее открытие получает новый ключ', () async {
      final repo = _RecordingOrdersRepository();
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      expect(await cubit.openContact('bid-1'), isTrue);
      expect(await cubit.openContact('bid-1'), isTrue);

      expect(repo.contactKeys, hasLength(2));
      expect(repo.contactKeys.last, isNot(repo.contactKeys.first));
    });

    test(
      'сбой refetch после списания — успех операции, ключ сохранён',
      () async {
        final repo = _RecordingOrdersRepository()..failById = true;
        final cubit = OrderDetailsCubit(repo, 'order-1');
        addTearDown(cubit.close);

        // Списание прошло, упал только добирающий GET.
        expect(await cubit.openContact('bid-1'), isTrue);
        expect(cubit.state.actionError, isNull);
        expect(cubit.state.busy, isFalse);

        // Повторный тап уходит тем же ключом: бэкенд вернёт закэшированный
        // успешный ответ без второго списания.
        expect(await cubit.openContact('bid-1'), isTrue);

        expect(repo.contactKeys, hasLength(2));
        expect(repo.contactKeys.last, repo.contactKeys.first);
      },
    );
  });
}

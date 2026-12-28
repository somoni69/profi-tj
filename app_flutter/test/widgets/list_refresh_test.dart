import 'dart:async';

import 'package:flutter/material.dart' hide Page;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/core/widgets/common_widgets.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chats_page.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/feed_cubit.dart';
import 'package:profi_tj/features/orders/presentation/pages/feed_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/my_bids_page.dart';
import 'package:profi_tj/features/orders/presentation/pages/my_orders_page.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/pages/wallet_page.dart';

import '../helpers/harness.dart';

const _count = 30;
final _date = DateTime(2026, 1, 1);

final _orders = Page<Order>(
  items: [
    for (var i = 0; i < _count; i++)
      Order(
        id: 'order-$i',
        title: 'Заказ $i',
        description: 'Описание',
        categoryId: 'cat-1',
        createdAt: _date,
        clientId: 'client-1',
      ),
  ],
);

final _bids = Page<Bid>(
  items: [
    for (var i = 0; i < _count; i++)
      Bid(
        id: 'bid-$i',
        orderId: 'order-$i',
        message: 'Отклик $i',
        createdAt: _date,
      ),
  ],
);

final _threads = Page<ChatThread>(
  items: [
    for (var i = 0; i < _count; i++)
      ChatThread(
        id: 'chat-$i',
        orderId: 'order-$i',
        orderTitle: 'Заказ $i',
        interlocutorId: 'user-$i',
        interlocutorName: 'Мастер $i',
      ),
  ],
);

final _wallet = Wallet(
  balance: 50,
  bonusBalance: 0,
  transactions: [
    for (var i = 0; i < _count; i++)
      WalletTransaction(
        id: 'tx-$i',
        type: TransactionType.topup,
        amount: 50,
        balanceType: 'real',
        balanceAfter: 50,
        createdAt: _date,
      ),
  ],
);

/// Первая загрузка отвечает сразу, повторная висит, пока тест не решит
/// её исход через [reload].
class _Gate {
  int _calls = 0;
  final Completer<void> reload = Completer<void>();

  Future<T> reply<T>(T value) async {
    if (_calls++ > 0) await reload.future;
    return value;
  }
}

class _OrdersRepository extends Fake implements OrdersRepository {
  _OrdersRepository(this._gate);

  final _Gate _gate;

  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) => _gate.reply(_orders);

  @override
  Future<Page<Order>> myOrders({int page = 1}) => _gate.reply(_orders);

  @override
  Future<Page<Bid>> myBids({int page = 1}) => _gate.reply(_bids);
}

class _ChatRepository extends Fake implements ChatRepository {
  _ChatRepository(this._gate);

  final _Gate _gate;

  @override
  Future<Page<ChatThread>> threads({int page = 1}) => _gate.reply(_threads);
}

class _WalletRepository extends Fake implements WalletRepository {
  _WalletRepository(this._gate, this._value);

  final _Gate _gate;
  final Wallet _value;

  @override
  Future<Wallet> wallet({int page = 1}) => _gate.reply(_value);
}

/// Скелетон пульсирует бесконечно, поэтому во время загрузки вместо
/// pumpAndSettle прокручиваем время с запасом на все переходы.
Future<void> _pumpTransitions(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

ScrollableState _listScroll(WidgetTester tester) => tester.state(
  find
      .descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byType(Scrollable),
      )
      .first,
);

Future<void> _open(
  WidgetTester tester,
  Widget page,
  void Function() registerRepository,
) async {
  await setupDemoDependencies();
  await loginDemo();
  registerRepository();
  await tester.pumpWidget(wrapWithL10n(page));
  await tester.pumpAndSettle();
}

void _replaceOrders(_Gate gate) {
  getIt.unregister<OrdersRepository>();
  getIt.registerSingleton<OrdersRepository>(_OrdersRepository(gate));
}

void _replaceChats(_Gate gate) {
  getIt.unregister<ChatRepository>();
  getIt.registerSingleton<ChatRepository>(_ChatRepository(gate));
}

void _replaceWallet(_Gate gate, Wallet wallet) {
  getIt.unregister<WalletRepository>();
  getIt.registerSingleton<WalletRepository>(_WalletRepository(gate, wallet));
}

void main() {
  tearDown(tearDownDependencies);

  final cases = <String, ({Widget page, void Function(_Gate) register})>{
    'лента': (page: const FeedPage(), register: _replaceOrders),
    'мои заказы': (page: const MyOrdersPage(), register: _replaceOrders),
    'мои отклики': (page: const MyBidsPage(), register: _replaceOrders),
    'чаты': (page: const ChatsPage(), register: _replaceChats),
    'кошелёк': (
      page: const WalletPage(),
      register: (gate) => _replaceWallet(gate, _wallet),
    ),
  };

  for (final MapEntry(key: name, value: testCase) in cases.entries) {
    testWidgets('$name: обновление и его сбой не убирают список', (
      tester,
    ) async {
      final gate = _Gate();
      await _open(tester, testCase.page, () => testCase.register(gate));

      await tester.drag(find.byType(RefreshIndicator), const Offset(0, -300));
      await tester.pumpAndSettle();
      final scroll = _listScroll(tester);
      final offset = scroll.position.pixels;
      expect(offset, greaterThan(0));

      unawaited(
        tester
            .widget<RefreshIndicator>(find.byType(RefreshIndicator))
            .onRefresh(),
      );
      await _pumpTransitions(tester);

      // Тот же State прокрутки: список не пересоздан, каскад не переигран.
      expect(find.byType(LoadingView), findsNothing);
      expect(_listScroll(tester), same(scroll));
      expect(scroll.position.pixels, offset);

      gate.reload.completeError(const NetworkFailure());
      await _pumpTransitions(tester);

      expect(find.byType(ErrorView), findsNothing);
      expect(_listScroll(tester), same(scroll));
      expect(scroll.position.pixels, offset);
      expect(find.text('Нет связи. Проверьте интернет'), findsOneWidget);
    });
  }

  testWidgets('кошелёк с пустой историей: баланс виден во время обновления', (
    tester,
  ) async {
    final gate = _Gate();
    await _open(
      tester,
      const WalletPage(),
      () => _replaceWallet(gate, const Wallet(balance: 50, bonusBalance: 0)),
    );

    unawaited(
      tester.widget<RefreshIndicator>(find.byType(RefreshIndicator)).onRefresh(),
    );
    await _pumpTransitions(tester);

    expect(find.byType(LoadingView), findsNothing);
    expect(find.byKey(const Key('real_balance_card')), findsOneWidget);
  });

  testWidgets('лента: новый фильтр показывает скелетон, а сбой — ошибку '
      'с повтором', (tester) async {
    final gate = _Gate();
    await _open(tester, const FeedPage(), () => _replaceOrders(gate));
    expect(find.text('Заказ 0'), findsOneWidget);

    final cubit = BlocProvider.of<FeedCubit>(
      tester.element(find.byKey(const Key('feed_city_filter'))),
    );
    unawaited(cubit.applyFilters(cityId: 'city-khujand'));
    await _pumpTransitions(tester);

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.text('Заказ 0'), findsNothing);

    gate.reload.completeError(const NetworkFailure());
    await _pumpTransitions(tester);

    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Заказ 0'), findsNothing);
    final error = tester.widget<ErrorView>(find.byType(ErrorView));
    expect(error.failure, isA<NetworkFailure>());
    expect(error.onRetry, isNotNull);
  });
}

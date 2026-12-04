import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/orders/data/models/order_models.dart';
import 'package:profi_tj/features/wallet/data/models/wallet_models.dart';

/// Контракт разбора моделей после волн аудита: клиент не должен падать,
/// если сервер не отдаёт поля, скрытые от текущего пользователя.
void main() {
  group('Заказ без скрытых полей (мастер, не владелец)', () {
    // OrderResource мастеру не отдаёт client_id, attachments и client.phone.
    final json = {
      'id': 'order-1',
      'title': 'Течёт кран',
      'description': 'Кран течёт',
      'budget_tjs': '80.00',
      'category': {'id': 'cat-1', 'name_ru': 'Сантехника', 'name_tg': 'Сантехника'},
      'city': {'id': 'city-1', 'name_ru': 'Душанбе', 'name_tg': 'Душанбе'},
      'district': null,
      'address_text': 'ул. Рустави, 10',
      'urgency': 'flexible',
      'status': 'published',
      'bids_count': 3,
      'created_at': '2026-11-20T10:00:00+05:00',
      'client': {'name': 'Фирдавс'},
      'chosen_specialist_id': null,
    };

    test('OrderModel.fromApiJson переживает отсутствие client_id/attachments', () {
      final model = OrderModel.fromApiJson(json);
      expect(model.clientId, isNull);
      expect(model.attachments, isEmpty);
      expect(model.clientPhone, isNull);
      expect(model.clientName, 'Фирдавс');
      expect(model.budgetTjs, 80);
    });

    test('OrderModel.fromApiJson берёт телефон из client, если он есть', () {
      final model = OrderModel.fromApiJson({
        ...json,
        'client': {'name': 'Фирдавс', 'phone': '+992901234567'},
      });
      expect(model.clientPhone, '+992901234567');
      expect(model.clientName, 'Фирдавс');
    });

    test('OrderModel.fromApiJson без поля client вообще', () {
      final model = OrderModel.fromApiJson({...json}..remove('client'));
      expect(model.clientName, isNull);
      expect(model.clientPhone, isNull);
    });
  });

  group('Отклик без необязательных полей', () {
    test('BidModel.fromJson без order/specialist/цены', () {
      final model = BidModel.fromJson({
        'id': 'bid-1',
        'message': 'Приеду сегодня',
        'status': 'sent',
        'created_at': '2026-11-20T10:00:00+05:00',
      });
      expect(model.id, 'bid-1');
      expect(model.orderId, isNull);
      expect(model.order, isNull);
      expect(model.specialist, isNull);
      expect(model.proposedPriceTjs, isNull);
      expect(model.specialistPhone, isNull);
      expect(model.paidAmountTjs, 0);
      expect(model.toEntity().orderId, '');
    });

    test('BidModel.fromJson со specialist без вложенных полей', () {
      final model = BidModel.fromJson({
        'id': 'bid-2',
        'specialist': {'id': 'spec-1'},
        'message': 'Приеду',
        'created_at': '2026-11-20T10:00:00+05:00',
      });
      expect(model.specialist?.id, 'spec-1');
      expect(model.specialist?.name, '');
      expect(model.status, 'sent');
    });
  });

  group('Кошелёк: транзакции в конверте пагинации', () {
    Map<String, dynamic> tx(String id, String amount) => {
          'id': id,
          'type': 'topup',
          'amount_tjs': amount,
          'balance_type': 'real',
          'balance_after_tjs': '50.00',
          'description': 'Пополнение',
          'created_at': '2026-11-20T10:00:00+05:00',
        };

    test('data.transactions как {data, links, meta}', () {
      final model = WalletModel.fromJson({
        'balance_tjs': '50.00',
        'bonus_balance_tjs': '5.00',
        'transactions': {
          'data': [tx('tx-1', '50.00')],
          'links': {'first': null, 'last': null},
          'meta': {'current_page': 1, 'last_page': 2, 'per_page': 20, 'total': 25},
        },
      });
      expect(model.transactions.length, 1);
      expect(model.transactions.first.id, 'tx-1');
      expect(model.transactions.first.amountTjs, 50);
      expect(model.balanceTjs, 50);
      expect(model.bonusBalanceTjs, 5);
    });

    test('data.transactions плоским массивом (старый формат)', () {
      final model = WalletModel.fromJson({
        'balance_tjs': '50.00',
        'transactions': [tx('tx-1', '50.00'), tx('tx-2', '5.00')],
      });
      expect(model.transactions.length, 2);
    });

    test('data.transactions конвертом без данных — пустой список', () {
      final model = WalletModel.fromJson({
        'balance_tjs': '50.00',
        'transactions': {
          'data': [],
          'links': {},
          'meta': {'current_page': 1, 'last_page': 1},
        },
      });
      expect(model.transactions, isEmpty);
    });
  });
}

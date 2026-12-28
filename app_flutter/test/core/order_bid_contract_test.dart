import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/orders/data/models/order_models.dart';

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

}

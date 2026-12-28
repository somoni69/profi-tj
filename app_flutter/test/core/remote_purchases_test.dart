import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/chat/data/repositories/remote_chat_repository.dart';
import 'package:profi_tj/features/purchases/data/remote_purchases_repository.dart';
import 'package:profi_tj/features/purchases/domain/entities.dart';

import '../helpers/fake_http.dart';

void main() {
  test('GET /plans и GET /purchases разбираются по контракту', () async {
    final adapter = FakeAdapter(
      (options) async => jsonResponse(200, {
        'data': options.path == '/plans'
            ? {
                'chat_price_tjs': '5.00',
                'payments_enabled': true,
                'plans': [
                  {
                    'code': 'usto',
                    'name_ru': 'Усто',
                    'name_tg': 'Усто',
                    'responses': 10,
                    'price_tjs': '100.00',
                  },
                ],
              }
            : {
                'responses_left': 7,
                'company_until': null,
                'payment_details': 'Карта 1234',
                'purchases': [
                  {
                    'id': 'p-1',
                    'kind': 'chat',
                    'status': 'pending',
                    'specialist_id': 's-1',
                    'amount_tjs': '5.00',
                  },
                ],
              },
      }),
    );
    final repo = RemotePurchasesRepository(fakeApi(adapter));

    final prices = await repo.prices();
    expect(prices.chatPrice, 5);
    expect(prices.plans.single.price, 100);

    final overview = await repo.overview();
    expect(overview.responsesLeft, 7);
    expect(overview.pendingChat('s-1')!.amount, 5);
    expect(overview.pendingChat('s-2'), isNull);
  });

  test('неоплаченный чат с мастером → PaymentRequiredFailure', () async {
    final adapter = FakeAdapter(
      (_) async => jsonResponse(402, {'message': 'Оплатите чат'}),
    );
    await expectLater(
      RemoteChatRepository(fakeApi(adapter)).openWithSpecialist('s-1'),
      throwsA(isA<PaymentRequiredFailure>()),
    );
    expect(adapter.requests.single.path, '/chats');
    expect(adapter.requests.single.data, {'specialist_id': 's-1'});
    expect(PurchaseKind.chat.name, 'chat');
  });
}

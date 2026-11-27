import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';

import '../helpers/harness.dart';

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  test('demo: смешанное списание лида возвращается на те же балансы (bonus+real)', () async {
    await loginDemo();
    final store = getIt<DemoStore>();
    final lead = store.orderById('order-201').categoryLeadPrice;

    // Бонуса не хватает на 2 сомони: списание 3 bonus + 2 real (при lead=5).
    store.bonusBalance = lead - 2;
    store.balance = 50;

    final bid = store.createBid('order-201', message: 'Приеду');
    expect(bid.paidAmount, lead);
    expect(store.bonusBalance, 0);
    expect(store.balance, 48);

    // Отмена: свой отклик возвращается split-ом (bonus→bonus, real→real),
    // чужие отклики (bid-301/302) не кредитуют кошелёк текущего пользователя.
    store.cancel('order-201');
    expect(store.bonusBalance, lead - 2);
    expect(store.balance, 50);
  });

  test('demo: чистый бонусный отклик возвращается целиком на бонус', () async {
    await loginDemo();
    final store = getIt<DemoStore>();
    final lead = store.orderById('order-201').categoryLeadPrice;
    store.bonusBalance = 100;
    store.balance = 50;

    store.createBid('order-201', message: 'Приеду');
    expect(store.bonusBalance, 100 - lead);
    expect(store.balance, 50);

    store.cancel('order-201');
    expect(store.bonusBalance, 100);
    expect(store.balance, 50);
  });
}
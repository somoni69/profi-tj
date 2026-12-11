import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/pages/topup_page.dart';

import '../helpers/harness.dart';

/// Кошелёк с инвойсом платёжного сервиса: страница открывает ссылку.
class _InvoiceWalletRepository implements WalletRepository {
  @override
  Future<Wallet> wallet({int page = 1}) async =>
      const Wallet(balance: 0, bonusBalance: 0);

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) async =>
      TopupInvoice(
        invoiceId: 'inv-1',
        checkoutUrl: 'https://smartpay.tj/checkout/inv-1',
        amount: amount,
      );
}

/// Подмена канала url_launcher: `launch` отвечает [result] или бросает
/// [PlatformException].
void _mockLauncher({bool result = false, PlatformException? error}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.flutter.io/url_launcher'),
    (call) async {
      if (call.method == 'launch') {
        if (error != null) throw error;
        return result;
      }
      return null;
    },
  );
}

void main() {
  tearDown(tearDownDependencies);
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      null,
    );
  });

  testWidgets('ссылка на оплату не открылась — снекбар с понятным текстом', (
    tester,
  ) async {
    await setupDemoDependencies();
    getIt.unregister<WalletRepository>();
    getIt.registerSingleton<WalletRepository>(_InvoiceWalletRepository());
    _mockLauncher();

    await tester.pumpWidget(wrapWithL10n(const TopupPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('topup_pay_button')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось открыть ссылку на оплату'), findsOneWidget);
  });

  testWidgets('url_launcher бросил PlatformException — тоже снекбар', (
    tester,
  ) async {
    await setupDemoDependencies();
    getIt.unregister<WalletRepository>();
    getIt.registerSingleton<WalletRepository>(_InvoiceWalletRepository());
    _mockLauncher(
      error: PlatformException(code: 'activity_not_found'),
    );

    await tester.pumpWidget(wrapWithL10n(const TopupPage()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('topup_pay_button')));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось открыть ссылку на оплату'), findsOneWidget);
  });
}

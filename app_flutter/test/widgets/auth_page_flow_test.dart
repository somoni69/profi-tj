import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/router/app_router.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/auth/presentation/pages/auth_page.dart';

import '../helpers/harness.dart';

class _MockAuth extends Mock implements AuthRepository {}

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');

Future<GoRouter> _pumpApp(WidgetTester tester) async {
  await setupDemoDependencies(initialPrefs: {'onboarding_done': true});
  final router = buildRouter(getIt<AuthCubit>(), getIt<SettingsCubit>());
  addTearDown(router.dispose);
  await tester.pumpWidget(wrapWithRouter(router));
  await tester.pumpAndSettle();
  return router;
}

Future<void> _requestCode(WidgetTester tester, String phone) async {
  await tester.enterText(find.byKey(const Key('phone_field')), phone);
  await tester.ensureVisible(find.text('Получить код'));
  await tester.tap(find.text('Получить код'));
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump();
}

TextField _field(WidgetTester tester, String key) =>
    tester.widget<TextField>(find.byKey(Key(key)));

void main() {
  tearDown(tearDownDependencies);

  testWidgets('вставка номера с +992 поверх вписанного кода', (tester) async {
    await setupDemoDependencies();
    await tester.pumpWidget(wrapWithL10n(const AuthPage()));
    await tester.pumpAndSettle();

    await _requestCode(tester, '+992 +992901234567');

    expect(find.text('Код отправлен на +992 90 123 45 67'), findsOneWidget);
  });

  testWidgets('поля подсказывают номер и код из SMS', (tester) async {
    await setupDemoDependencies();
    await tester.pumpWidget(wrapWithL10n(const AuthPage()));
    await tester.pumpAndSettle();
    expect(_field(tester, 'phone_field').autofillHints, [
      AutofillHints.telephoneNumber,
    ]);

    await _requestCode(tester, '901234567');
    expect(_field(tester, 'code_field').autofillHints, [
      AutofillHints.oneTimeCode,
    ]);
    // Отдельный элемент для TalkBack, а не слитый с текстом вокруг.
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.getSemantics(find.byKey(const Key('code_field'))).label,
      'Введите код из 4 цифр',
    );
  });

  testWidgets('неверный код освобождает ячейки, ошибка остаётся', (
    tester,
  ) async {
    await setupDemoDependencies();
    await tester.pumpWidget(wrapWithL10n(const AuthPage()));
    await tester.pumpAndSettle();
    await _requestCode(tester, '901234567');

    await tester.enterText(find.byKey(const Key('code_field')), '0000');
    await tester.pump();
    await tester.pump();

    expect(_field(tester, 'code_field').controller!.text, isEmpty);
    expect(find.text('Неверный код'), findsOneWidget);
  });

  testWidgets('системное «назад» с кода возвращает к номеру', (tester) async {
    final router = await _pumpApp(tester);
    router.push('/auth');
    await tester.pumpAndSettle();
    await _requestCode(tester, '901234567');
    expect(find.byKey(const Key('code_field')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.byKey(const Key('phone_field')), findsOneWidget);
    expect(_field(tester, 'phone_field').controller!.text, '+992 90 123 45 67');
  });

  testWidgets('«Продолжить без входа» возвращает к черновику заказа', (
    tester,
  ) async {
    final router = await _pumpApp(tester);
    router.push('/order/create');
    await tester.pumpAndSettle();
    router.push('/auth?returnTo=%2Forder%2Fcreate');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Продолжить без входа'));
    await tester.tap(find.text('Продолжить без входа'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthPage), findsNothing);
    expect(find.text('Новый заказ'), findsOneWidget);
  });

  testWidgets('код отправить нечем — объяснение на экране номера', (
    tester,
  ) async {
    await setupDemoDependencies();
    final repo = _MockAuth();
    when(() => repo.sendOtp(any()))
        .thenThrow(const ServerFailure(statusCode: 503, otpUnavailable: true));
    await getIt.unregister<AuthRepository>();
    getIt.registerSingleton<AuthRepository>(repo);
    await tester.pumpWidget(
      wrapWithL10n(const AuthPage(), locale: const Locale('tg')),
    );
    await tester.pumpAndSettle();
    final l10n = lookupAppL10n(const Locale('tg'));

    await tester.enterText(find.byKey(const Key('phone_field')), '901234567');
    await tester.tap(find.text(l10n.sendCode));
    await tester.pumpAndSettle();

    expect(find.text(l10n.errorOtpUnavailable), findsOneWidget);
    expect(find.byKey(const Key('code_field')), findsNothing);
  });

  testWidgets('ссылка на политику: открывается сайт, сбой виден', (
    tester,
  ) async {
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_launcher, (
      call,
    ) async {
      if (call.method != 'launch') return null;
      opened.add((call.arguments as Map)['url'] as String);
      return false;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _launcher,
        null,
      ),
    );
    await setupDemoDependencies();
    await tester.pumpWidget(wrapWithL10n(const AuthPage()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('auth_privacy_link')));
    await tester.tap(find.byKey(const Key('auth_privacy_link')));
    await tester.pumpAndSettle();

    expect(opened.single, endsWith('/privacy'));
    expect(opened.single, startsWith('https://'));
    expect(find.text('Не удалось открыть ссылку'), findsOneWidget);
  });
}

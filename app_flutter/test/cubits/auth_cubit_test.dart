import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/push/push_registration_service.dart';
import 'package:profi_tj/core/push/push_token_provider.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/orders/data/order_draft_prefs.dart';
import 'package:profi_tj/features/orders/data/pending_bids_viewed.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_draft_cubit.dart';
import 'package:profi_tj/features/auth/presentation/cubit/otp_cubit.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  group('AuthCubit bootstrap', () {
    test('без токена — guest', () {
      final auth = getIt<AuthCubit>();
      expect(auth.state.status, AuthStatus.guest);
      expect(auth.state.isGuest, isTrue);
      expect(auth.state.role, UserRole.client);
    });

    test('восстанавливает сессию по токену через репозиторий', () async {
      await loginDemo();
      final prefs = getIt<SharedPreferences>();
      expect(prefs.getString('auth_user_json'), isNotNull);

      // Новый AuthCubit поверх того же хранилища — сессия восстановлена.
      final restored = AuthCubit(
        repository: getIt<AuthRepository>(),
        tokenStorage: getIt<TokenStorage>(),
        prefs: prefs,
        events: getIt<SessionEvents>(),
      );
      addTearDown(restored.close);
      await restored.bootstrap();
      expect(restored.state.isAuthenticated, isTrue);
      // Полный номер приходит из репозитория, а не из маскированного кэша.
      expect(restored.state.user!.phone, '+992901234567');
    });

    test('401 событие → принудительный logout', () async {
      await loginDemo();
      final auth = getIt<AuthCubit>();
      expect(auth.state.isAuthenticated, isTrue);
      getIt<SessionEvents>().emitUnauthorized();
      await Future<void>.delayed(Duration.zero);
      expect(auth.state.status, AuthStatus.guest);
      expect(await getIt<TokenStorage>().readToken(), isNull);
      expect(getIt<SharedPreferences>().getString('auth_user_json'), isNull);
    });

    test('после 401 вход в том же запуске снова отправляет push-токен', () async {
      final sent = <String?>[];
      if (getIt.isRegistered<PushRegistrationService>()) {
        await getIt.unregister<PushRegistrationService>();
      }
      final push = PushRegistrationService(
        provider: _FixedPushTokenProvider(),
        sendToken: (token) async => sent.add(token),
      );
      getIt.registerSingleton<PushRegistrationService>(push);

      await loginDemo();
      await Future<void>.delayed(Duration.zero);
      getIt<SessionEvents>().emitUnauthorized();
      await Future<void>.delayed(Duration.zero);
      await loginDemo(phone: '+992900000000');
      await Future<void>.delayed(Duration.zero);

      expect(sent, ['token-1', 'token-1']);
    });

    test('недоступная сеть при bootstrap не стирает токен и сессию', () async {
      await loginDemo();
      final tokens = InMemoryTokenStorage();
      await tokens.writeToken('remote-token');
      final repo = _MockAuthRepository();
      when(() => repo.me()).thenThrow(const NetworkFailure());

      final auth = AuthCubit(
        repository: repo,
        tokenStorage: tokens,
        prefs: getIt<SharedPreferences>(),
        events: getIt<SessionEvents>(),
      );
      addTearDown(auth.close);
      await auth.bootstrap();

      expect(auth.state.isAuthenticated, isTrue);
      expect(await tokens.readToken(), 'remote-token');
    });

    test('401 при bootstrap стирает токен и сессию', () async {
      await loginDemo();
      final tokens = InMemoryTokenStorage();
      await tokens.writeToken('remote-token');
      final repo = _MockAuthRepository();
      when(() => repo.me()).thenThrow(const UnauthorizedFailure());

      final auth = AuthCubit(
        repository: repo,
        tokenStorage: tokens,
        prefs: getIt<SharedPreferences>(),
        events: getIt<SessionEvents>(),
      );
      addTearDown(auth.close);
      await auth.bootstrap();

      expect(auth.state.isGuest, isTrue);
      expect(await tokens.readToken(), isNull);
      expect(getIt<SharedPreferences>().getString('auth_user_json'), isNull);
    });
  });

  test('updateName меняет имя в сессии и в сохранённом профиле', () async {
    await loginDemo();
    final auth = getIt<AuthCubit>();

    await auth.updateName('Усто Карим');

    expect(auth.state.user!.name, 'Усто Карим');
    expect(
      getIt<SharedPreferences>().getString('auth_user_json'),
      contains('Усто Карим'),
    );
  });

  group('OTP demo-флоу', () {
    test('валидный +992 → шаг кода, resend 60с', () async {
      final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('+992 90 123 45 67');
      await otp.sendCode();
      expect(otp.state.step, OtpStep.code);
      expect(otp.state.phone, '+992901234567');
      expect(otp.state.resendSeconds, 60);
      expect(otp.state.challenge!.channel, 'telegram');
    });

    test('невалидный телефон → ValidationFailure, шаг не меняется', () async {
      final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('+1 555 000');
      await otp.sendCode();
      expect(otp.state.step, OtpStep.phone);
      expect(otp.state.error, isA<ValidationFailure>());
    });

    test('код 1111 → вход; неверный код → invalidCode', () async {
      final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('901234567');
      await otp.sendCode();

      await otp.verify('9999');
      expect(otp.state.invalidCode, isTrue);
      expect(otp.state.verified, isFalse);
      expect(getIt<AuthCubit>().state.isAuthenticated, isFalse);

      await otp.verify('1111');
      expect(otp.state.verified, isTrue);
      expect(getIt<AuthCubit>().state.isAuthenticated, isTrue);
      expect(
        getIt<AuthCubit>().state.user!.id,
        getIt<DemoStore>().currentUser!.id,
      );
    });

    test('resend заблокирован, пока таймер > 0', () async {
      final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('+992901234567');
      await otp.sendCode();
      final challenge = otp.state.challenge;
      await otp.resend();
      expect(identical(otp.state.challenge, challenge), isTrue);
    });

    test(
      'editPhone возвращает к телефону, сбрасывает таймер и ошибку',
      () async {
        final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
        addTearDown(otp.close);
        otp.phoneChanged('+992901234567');
        await otp.sendCode();
        await otp.verify('9999');
        expect(otp.state.invalidCode, isTrue);

        otp.editPhone();
        expect(otp.state.step, OtpStep.phone);
        expect(otp.state.resendSeconds, 0);
        expect(otp.state.invalidCode, isFalse);
        expect(otp.state.phoneInput, '+992901234567');
      },
    );

    test('refreshResend считает остаток от дедлайна по wall-clock', () async {
      final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('+992901234567');
      await otp.sendCode();
      expect(otp.state.resendSeconds, 60);

      final now = DateTime.now();
      otp.refreshResend(now: now.add(const Duration(seconds: 30)));
      expect(otp.state.resendSeconds, 30);

      otp.refreshResend(now: now.add(const Duration(seconds: 61)));
      expect(otp.state.resendSeconds, 0);
    });

    test('codeChanged сбрасывает invalidCode при редактировании PIN', () async {
      final otp = OtpCubit(getIt<AuthRepository>(), getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('901234567');
      await otp.sendCode();
      await otp.verify('9999');
      expect(otp.state.invalidCode, isTrue);

      otp.codeChanged('1');
      expect(otp.state.invalidCode, isFalse);
    });

    test('429 при отправке кода: таймер из Retry-After, а не 60', () async {
      final repo = _MockAuthRepository();
      when(() => repo.sendOtp('+992901234567'))
          .thenThrow(const RateLimitFailure(retryAfterSeconds: 42));
      final otp = OtpCubit(repo, getIt<AuthCubit>());
      addTearDown(otp.close);

      otp.phoneChanged('+992 90 123 45 67');
      await otp.sendCode();

      expect(otp.state.error, isA<RateLimitFailure>());
      expect(otp.state.resendSeconds, 42);
      expect(otp.state.step, OtpStep.phone);
    });

    test('429 при повторной отправке: таймер из Retry-After', () async {
      final repo = _MockAuthRepository();
      var calls = 0;
      when(() => repo.sendOtp('+992901234567')).thenAnswer((_) async {
        calls++;
        if (calls == 1) {
          return const OtpChallenge(
            channel: 'telegram',
            expiresIn: 300,
            retryAfter: 0,
          );
        }
        throw const RateLimitFailure(retryAfterSeconds: 15);
      });
      final otp = OtpCubit(repo, getIt<AuthCubit>());
      addTearDown(otp.close);

      otp.phoneChanged('+992901234567');
      await otp.sendCode();
      expect(otp.state.resendSeconds, 0);

      await otp.resend();

      expect(otp.state.error, isA<RateLimitFailure>());
      expect(otp.state.resendSeconds, 15);
      expect(otp.state.sending, isFalse);
    });
  });

  group('Переключение роли', () {
    test('первая активация специалиста включает роль specialist', () async {
      await loginDemo();
      final auth = getIt<AuthCubit>();
      await auth.switchRole(UserRole.specialist);
      expect(auth.state.role, UserRole.specialist);
      expect(auth.state.user!.isSpecialistActivated, isTrue);
    });

    test('активация специалиста не начисляет деньги', () async {
      await loginDemo();
      final auth = getIt<AuthCubit>();
      final walletRepo = getIt<WalletRepository>();
      final before = await walletRepo.wallet();
      expect(before.bonusBalance, 0);
      expect(before.balance, 50);

      await auth.switchRole(UserRole.specialist);
      await auth.switchRole(UserRole.client);
      await auth.switchRole(UserRole.specialist);

      final after = await walletRepo.wallet();
      expect(after.bonusBalance, before.bonusBalance);
      expect(after.balance, before.balance);
    });

    test('logout очищает сессию и токен', () async {
      await loginDemo();
      final auth = getIt<AuthCubit>();
      // Очередь отметок просмотра — данные пользователя A: при logout
      // пользователю B доставаться не должна.
      final queue = getIt<PendingBidsViewedQueue>();
      await queue.enqueue('order-1');
      expect(queue.pending, ['order-1']);

      final prefs = getIt<SharedPreferences>();
      await prefs.setString(orderDraftPrefsKey, '{"address":"ул. Айни 1"}');
      expect(prefs.getString(OrderDraftCubit.draftKey), isNotNull);

      await auth.logout();

      expect(auth.state.isGuest, isTrue);
      expect(prefs.getString('auth_user_json'), isNull);
      expect(prefs.getString(OrderDraftCubit.draftKey), isNull);
      expect(queue.pending, isEmpty);
    });
  });
}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _FixedPushTokenProvider implements PushTokenProvider {
  @override
  Future<void> requestPermission() async {}

  @override
  Future<String?> getToken() async => 'token-1';

  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
}

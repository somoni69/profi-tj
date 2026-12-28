import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/session_events.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/auth/presentation/cubit/otp_cubit.dart';
import 'package:profi_tj/features/orders/data/order_draft_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/harness.dart';

class _MockAuth extends Mock implements AuthRepository {}

const _user = User(id: 'u1', phone: '+992901234567', name: 'Карим');
const _session = AuthSession(token: 'token-1', user: _user, isNewUser: false);

void main() {
  late _MockAuth repo;
  late InMemoryTokenStorage tokens;

  setUp(() async {
    await setupDemoDependencies();
    repo = _MockAuth();
    tokens = InMemoryTokenStorage();
    when(() => repo.logout()).thenAnswer((_) async {});
  });
  tearDown(tearDownDependencies);

  AuthCubit build() {
    final auth = AuthCubit(
      repository: repo,
      tokenStorage: tokens,
      prefs: getIt<SharedPreferences>(),
      events: getIt<SessionEvents>(),
    );
    addTearDown(auth.close);
    return auth;
  }

  group('Холодный старт', () {
    test('профиль с устройства показан, пока сервер молчит', () async {
      await build().onLoggedIn(_session);
      final reply = Completer<User>();
      when(() => repo.me()).thenAnswer((_) => reply.future);

      final auth = build();
      final done = auth.bootstrap();
      await Future<void>.delayed(Duration.zero);

      // Заставка снимается по этому статусу: ответа ещё нет.
      expect(auth.state.isAuthenticated, isTrue);
      expect(auth.state.user!.name, 'Карим');

      reply.complete(_user);
      await done;
      expect(auth.state.user!.phone, '+992901234567');
    });

    test('повреждённый профиль на устройстве не держит заставку', () async {
      await tokens.writeToken('token-1');
      await getIt<SharedPreferences>().setString('auth_user_json', '{"id":');
      when(() => repo.me()).thenThrow(const NetworkFailure());

      final auth = build();
      await auth.bootstrap();

      expect(auth.state.status, AuthStatus.guest);
      expect(await tokens.readToken(), 'token-1');
    });

    test('запустились без сети — профиль сверяется при возврате', () async {
      await build().onLoggedIn(_session);
      when(() => repo.me()).thenThrow(const NetworkFailure());
      final auth = build();
      await auth.bootstrap();
      expect(auth.state.user!.phone, isNot('+992901234567'));

      when(() => repo.me()).thenAnswer((_) async => _user);
      await auth.refreshIfStale();
      expect(auth.state.user!.phone, '+992901234567');

      // Подтверждённый профиль на каждый возврат не перезапрашиваем.
      await auth.refreshIfStale();
      verify(() => repo.me()).called(2);
    });

    test('ответ /auth/me после выхода не возвращает сессию', () async {
      await build().onLoggedIn(_session);
      final reply = Completer<User>();
      when(() => repo.me()).thenAnswer((_) => reply.future);
      final auth = build();
      final done = auth.bootstrap();
      await Future<void>.delayed(Duration.zero);

      await auth.logout();
      reply.complete(_user);
      await done;

      expect(auth.state.isGuest, isTrue);
      expect(getIt<SharedPreferences>().getString('auth_user_json'), isNull);
    });
  });

  testWidgets('выход без связи не ждёт сервер дольше нескольких секунд', (
    tester,
  ) async {
    final auth = build();
    await auth.onLoggedIn(_session);
    when(() => repo.logout()).thenAnswer((_) => Completer<void>().future);

    unawaited(auth.logout());
    await tester.pump();
    expect(auth.state.leaving, isTrue);

    await tester.pump(const Duration(seconds: 6));
    expect(auth.state.isGuest, isTrue);
    expect(await tokens.readToken(), isNull);
  });

  test('язык телефона доходит до аккаунта сразу после входа', () async {
    await getIt<SharedPreferences>().setString('settings_locale', 'tg');
    when(() => repo.updateLocale('tg'))
        .thenAnswer((_) async => _user.copyWith(locale: 'tg'));
    final auth = build();

    await auth.onLoggedIn(_session);
    await Future<void>.delayed(Duration.zero);

    expect(auth.state.user!.locale, 'tg');
  });

  group('Смена роли', () {
    test('второе переключение ждёт ответа первого', () async {
      final auth = build();
      await auth.onLoggedIn(_session);
      final reply = Completer<User>();
      when(() => repo.switchRole(UserRole.specialist))
          .thenAnswer((_) => reply.future);

      final first = auth.switchRole(UserRole.specialist);
      expect(auth.state.pendingRole, UserRole.specialist);
      await auth.switchRole(UserRole.client);
      verifyNever(() => repo.switchRole(UserRole.client));

      reply.complete(_user.copyWith(activeRole: UserRole.specialist));
      await first;
      expect(auth.state.role, UserRole.specialist);
      expect(auth.state.pendingRole, isNull);
    });

    test('повторная такая же ошибка тоже видна', () async {
      final auth = build();
      await auth.onLoggedIn(_session);
      when(() => repo.switchRole(UserRole.specialist))
          .thenThrow(const NetworkFailure());
      final errors = <Failure>[];
      final sub = auth.stream.listen((state) {
        if (state.error != null) errors.add(state.error!);
      });
      addTearDown(sub.cancel);

      await auth.switchRole(UserRole.specialist);
      await auth.switchRole(UserRole.specialist);
      await Future<void>.delayed(Duration.zero);

      expect(errors, hasLength(2));
      expect(auth.state.role, UserRole.client);
    });
  });

  group('Удаление аккаунта', () {
    test('сбой: сессия и черновик на месте, ошибка возвращается', () async {
      final auth = build();
      await auth.onLoggedIn(_session);
      await getIt<SharedPreferences>().setString(orderDraftPrefsKey, '{}');
      when(() => repo.deleteAccount()).thenThrow(const NetworkFailure());

      expect(await auth.deleteAccount(), isA<NetworkFailure>());
      expect(auth.state.isAuthenticated, isTrue);
      expect(
        getIt<SharedPreferences>().getString(orderDraftPrefsKey),
        isNotNull,
      );
    });

    test('ответ потерялся: 401 на повтор значит «удалён»', () async {
      final auth = build();
      await auth.onLoggedIn(_session);
      when(() => repo.deleteAccount()).thenThrow(const NetworkFailure());
      await auth.deleteAccount();
      when(() => repo.deleteAccount()).thenThrow(const UnauthorizedFailure());

      expect(await auth.deleteAccount(), isNull);
      expect(auth.state.isGuest, isTrue);
    });

    test('401 с первого раза — сессия истекла, аккаунт не удалён', () async {
      final auth = build();
      await auth.onLoggedIn(_session);
      when(() => repo.deleteAccount()).thenThrow(const UnauthorizedFailure());

      expect(await auth.deleteAccount(), isA<UnauthorizedFailure>());
    });
  });

  group('OTP', () {
    OtpCubit otp() {
      final cubit = OtpCubit(repo, build());
      addTearDown(cubit.close);
      return cubit;
    }

    test('назад к номеру и снова «Получить код» — без второго SMS', () async {
      when(() => repo.sendOtp(any())).thenAnswer(
        (_) async =>
            const OtpChallenge(channel: 'sms', expiresIn: 300, retryAfter: 60),
      );
      final cubit = otp()..phoneChanged('901234567');
      await cubit.sendCode();
      cubit.editPhone();

      await cubit.sendCode();
      expect(cubit.state.step, OtpStep.code);
      expect(cubit.state.resendSeconds, greaterThan(50));
      verify(() => repo.sendOtp('+992901234567')).called(1);

      // Другой номер — новый код.
      cubit
        ..editPhone()
        ..phoneChanged('907654321');
      await cubit.sendCode();
      verify(() => repo.sendOtp('+992907654321')).called(1);
    });

    test('503 без каналов доставки: шаг номера, ошибка, не ожидание', () async {
      when(
        () => repo.sendOtp(any()),
      ).thenThrow(const ServerFailure(statusCode: 503, otpUnavailable: true));
      final cubit = otp()..phoneChanged('901234567');

      await cubit.sendCode();

      expect(cubit.state.step, OtpStep.phone);
      expect(cubit.state.sending, isFalse);
      expect(cubit.state.error, isA<ServerFailure>());
    });

    test('неожиданный ответ не оставляет кнопку крутиться', () async {
      when(() => repo.sendOtp(any())).thenThrow(TypeError());
      final cubit = otp()..phoneChanged('901234567');

      await cubit.sendCode();

      expect(cubit.state.sending, isFalse);
      expect(cubit.state.error, isA<UnknownFailure>());
    });
  });
}

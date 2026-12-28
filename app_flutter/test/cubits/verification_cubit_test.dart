import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/features/verification/data/repositories/remote_verification_repository.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';
import 'package:profi_tj/features/verification/presentation/cubit/verification_cubit.dart';

import '../helpers/fake_http.dart';

class _Repository extends Mock implements VerificationRepository {}

const _verified = SocialLinks(instagram: 'usto.karim', verified: true);

void main() {
  late _Repository repo;
  late VerificationCubit cubit;

  void answerSave(Future<SocialLinks> Function() answer) => when(
    () => repo.saveSocials(
      instagram: any(named: 'instagram'),
      telegram: any(named: 'telegram'),
    ),
  ).thenAnswer((_) => answer());

  setUp(() {
    repo = _Repository();
    cubit = VerificationCubit(repo);
    addTearDown(cubit.close);
  });

  group('Загрузка', () {
    test('знак снят администратором: причина на месте', () async {
      const revoked = SocialLinks(
        telegram: 'usto',
        revokedReason: 'Чужой профиль',
      );
      when(repo.socials).thenAnswer((_) async => revoked);
      await cubit.load();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.socials, revoked);
    });

    test('сбой не выдаёт заглушку за ответ, повтор загружает', () async {
      when(repo.socials).thenAnswer((_) async => throw const NetworkFailure());
      await cubit.load();
      expect(cubit.state.loaded, isFalse);
      expect(cubit.state.error, isA<NetworkFailure>());

      when(repo.socials).thenAnswer((_) async => _verified);
      await cubit.load();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.error, isNull);
    });
  });

  group('Сохранение', () {
    test('уходит набранное без пробелов, пустое поле — null', () async {
      answerSave(() async => _verified);
      expect(await cubit.save(instagram: ' @usto.karim ', telegram: ' '), isNull);
      verify(
        () => repo.saveSocials(instagram: '@usto.karim', telegram: null),
      ).called(1);
      expect(cubit.state.saved, isTrue);
      expect(cubit.state.saving, isFalse);
      expect(cubit.state.socials, _verified);
    });

    test('пустая форма: подсказка вместо запроса, правка её убирает', () async {
      expect(
        await cubit.save(instagram: '', telegram: ' '),
        isA<ValidationFailure>(),
      );
      expect(cubit.state.linkMissing, isTrue);
      verifyNever(
        () => repo.saveSocials(
          instagram: any(named: 'instagram'),
          telegram: any(named: 'telegram'),
        ),
      );
      cubit.edited();
      expect(cubit.state.linkMissing, isFalse);
    });

    test('сохранённые ссылки можно убрать', () async {
      when(repo.socials).thenAnswer((_) async => _verified);
      await cubit.load();
      answerSave(() async => const SocialLinks());
      expect(await cubit.save(instagram: '', telegram: ''), isNull);
      verify(() => repo.saveSocials(instagram: null, telegram: null)).called(1);
      expect(cubit.state.socials.verified, isFalse);
    });

    test('отказ по полю относится только к нему и уходит с правкой', () async {
      answerSave(
        () async => throw const ValidationFailure(
          errors: {
            'telegram': ['Проверьте имя в Telegram.'],
          },
        ),
      );
      await cubit.save(instagram: 'usto', telegram: '!');
      expect(cubit.state.saving, isFalse);
      expect(cubit.state.saved, isFalse);
      expect(cubit.state.fieldFailure('instagram'), isNull);
      expect(
        cubit.state.fieldFailure('telegram')?.fieldError,
        'Проверьте имя в Telegram.',
      );
      cubit.edited();
      expect(cubit.state.error, isNull);
    });

    test('двойное нажатие — один запрос', () async {
      final gate = Completer<SocialLinks>();
      answerSave(() => gate.future);
      final first = cubit.save(instagram: 'usto', telegram: '');
      expect(cubit.state.saving, isTrue);
      await cubit.save(instagram: 'usto', telegram: '');
      gate.complete(_verified);
      await first;
      verify(
        () => repo.saveSocials(instagram: 'usto', telegram: null),
      ).called(1);
      expect(cubit.state.saving, isFalse);
    });

    test('чтение, начатое до сохранения, его не затирает', () async {
      final slow = Completer<SocialLinks>();
      when(repo.socials).thenAnswer((_) => slow.future);
      final loading = cubit.load();
      answerSave(() async => _verified);
      await cubit.save(instagram: 'usto.karim', telegram: '');
      slow.complete(const SocialLinks());
      await loading;
      expect(cubit.state.socials, _verified);
      expect(cubit.state.loading, isFalse);
    });

    test('сбой обновления после сохранения не повторяет «сохранено»', () async {
      answerSave(() async => _verified);
      await cubit.save(instagram: 'usto.karim', telegram: '');
      when(repo.socials).thenAnswer((_) async => throw const NetworkFailure());
      await cubit.load();
      expect(cubit.state.saved, isFalse);
      expect(cubit.state.error, isA<NetworkFailure>());
      expect(cubit.state.socials, _verified);
    });

    test('экран закрыли раньше ответа: сбой всё равно возвращается', () async {
      final gate = Completer<SocialLinks>();
      answerSave(() => gate.future);
      final result = cubit.save(instagram: 'usto', telegram: '');
      await cubit.close();
      gate.completeError(const NetworkFailure());
      expect(await result, isA<NetworkFailure>());
    });
  });

  test('запрос: оба ключа всегда, ответ разобран', () async {
    final adapter = FakeAdapter(
      (_) async => jsonResponse(200, {
        'data': {
          'instagram': null,
          'telegram': 'usto',
          'verified': false,
          'revoked_reason': 'Чужой профиль',
        },
      }),
    );
    final socials = await RemoteVerificationRepository(
      fakeApi(adapter),
    ).saveSocials(instagram: null, telegram: 'usto');
    expect(adapter.requests.single.method, 'PUT');
    expect(adapter.requests.single.path, '/specialist/socials');
    expect(adapter.requests.single.data, {
      'instagram': null,
      'telegram': 'usto',
    });
    expect(
      socials,
      const SocialLinks(telegram: 'usto', revokedReason: 'Чужой профиль'),
    );
  });
}

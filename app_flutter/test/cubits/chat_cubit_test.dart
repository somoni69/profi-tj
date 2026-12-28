import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/cubit/chat_cubit.dart';

ChatMessage _msg(String id, DateTime at) =>
    ChatMessage(id: id, senderId: 'u1', body: id, createdAt: at);

class _Repo implements ChatRepository {
  _Repo(this.pages);

  /// Страницы уже в порядке old→new, как их отдаёт репозиторий.
  List<List<ChatMessage>> pages;
  final List<int> requested = [];
  final List<({String body, String? attachmentPath})> sent = [];
  Failure? failNext;

  /// Если задан — отправка ждёт его: тест держит запрос «в полёте».
  Completer<ChatMessage>? gate;

  /// Ошибка следующей отправки (проверка сброса sending).
  Failure? failNextSend;

  @override
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1}) async {
    final failure = failNext;
    failNext = null;
    if (failure != null) throw failure;
    requested.add(page);
    final items = page >= 1 && page <= pages.length
        ? pages[page - 1]
        : <ChatMessage>[];
    return Page(items: items, hasMore: page < pages.length, currentPage: page);
  }

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) async {
    sent.add((body: body, attachmentPath: attachmentPath));
    final failure = failNextSend;
    failNextSend = null;
    if (failure != null) throw failure;
    final pending = gate;
    if (pending != null) return pending.future;
    return _msg(
      'sent-${attachmentPath ?? body}',
      DateTime.utc(2026, 12, 9, 12),
    );
  }

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) =>
      throw UnimplementedError();

  @override
  Future<ChatThread?> threadForOrder(String orderId, {String? specialistId}) =>
      throw UnimplementedError();

  @override
  Future<Page<ChatThread>> threads({int page = 1}) =>
      throw UnimplementedError();
}

void main() {
  final t0 = DateTime.utc(2026, 12, 9, 8);
  final t1 = DateTime.utc(2026, 12, 9, 9);
  final t2 = DateTime.utc(2026, 12, 9, 10);
  final t3 = DateTime.utc(2026, 12, 9, 11);

  test('load берёт только страницу 1 и помнит, что история длиннее', () async {
    final repo = _Repo([
      [_msg('middle', t1), _msg('newest', t2)],
      [_msg('oldest', t0)],
    ]);
    final cubit = ChatCubit(repo, 'c1', 'u1');
    addTearDown(cubit.close);

    await cubit.load();

    expect(repo.requested, [1]);
    expect(cubit.state.loading, isFalse);
    expect(cubit.state.messages.map((m) => m.id), ['middle', 'newest']);
    expect(cubit.state.hasOlder, isTrue);
    expect(cubit.state.nextOlderPage, 2);
  });

  test(
    'loadOlder дописывает старые в начало и не ходит дальше последней',
    () async {
      final repo = _Repo([
        [_msg('middle', t1), _msg('newest', t2)],
        [_msg('oldest', t0)],
      ]);
      final cubit = ChatCubit(repo, 'c1', 'u1');
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.loadOlder();

      expect(repo.requested, [1, 2]);
      expect(cubit.state.messages.map((m) => m.id), [
        'oldest',
        'middle',
        'newest',
      ]);
      expect(cubit.state.hasOlder, isFalse);
      expect(cubit.state.loadingOlder, isFalse);

      await cubit.loadOlder();
      expect(repo.requested, [1, 2]);
    },
  );

  test(
    'refresh подмешивает новые и оставляет уже загруженную историю',
    () async {
      final repo = _Repo([
        [_msg('middle', t1), _msg('newest', t2)],
        [_msg('oldest', t0)],
      ]);
      final cubit = ChatCubit(repo, 'c1', 'u1');
      addTearDown(cubit.close);
      await cubit.load();
      await cubit.loadOlder();

      repo.pages[0] = [
        _msg('middle', t1),
        _msg('newest', t2),
        _msg('fresh', t3),
      ];
      await cubit.refresh();

      expect(cubit.state.loading, isFalse);
      expect(cubit.state.messages.map((m) => m.id), [
        'oldest',
        'middle',
        'newest',
        'fresh',
      ]);
      expect(cubit.state.hasOlder, isFalse);
      expect(repo.requested, [1, 2, 1]);
    },
  );

  test('send: пустой текст без фото — no-op, с фото — уходит', () async {
    final repo = _Repo([
      [_msg('newest', t2)],
    ]);
    final cubit = ChatCubit(repo, 'c1', 'u1');
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.send('   ');
    expect(repo.sent, isEmpty);

    await cubit.send('  ', attachmentPath: '/tmp/photo.jpg');
    expect(repo.sent, hasLength(1));
    expect(repo.sent.single.body, '');
    expect(repo.sent.single.attachmentPath, '/tmp/photo.jpg');
  });

  test('send: слишком длинный текст не уходит даже с фото', () async {
    final repo = _Repo([
      [_msg('newest', t2)],
    ]);
    final cubit = ChatCubit(repo, 'c1', 'u1');
    addTearDown(cubit.close);
    await cubit.load();

    await cubit.send('а' * 2001, attachmentPath: '/tmp/photo.jpg');
    expect(repo.sent, isEmpty);
  });

  test('сбой refresh не стирает открытую переписку', () async {
    final repo = _Repo([
      [_msg('newest', t2)],
    ]);
    final cubit = ChatCubit(repo, 'c1', 'u1');
    addTearDown(cubit.close);
    await cubit.load();
    repo.failNext = const NetworkFailure();

    await cubit.refresh();

    expect(cubit.state.messages.map((m) => m.id), ['newest']);
    expect(cubit.state.error, isNull);
  });

  group('Защита от двойной отправки', () {
    test('повторный send во время отправки не уходит в репозиторий', () async {
      final repo = _Repo([
        [_msg('newest', t2)],
      ]);
      final cubit = ChatCubit(repo, 'c1', 'u1');
      addTearDown(cubit.close);
      await cubit.load();

      // Отправка «в полёте»: репозиторий отвечает только по команде теста.
      final gate = Completer<ChatMessage>();
      repo.gate = gate;

      final first = cubit.send('Привет');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.sending, isTrue);
      expect(repo.sent, hasLength(1));

      // Второй тап по кнопке — сообщение уходит один раз.
      await cubit.send('Привет');
      expect(repo.sent, hasLength(1));

      gate.complete(_msg('sent-1', t3));
      await first;
      expect(cubit.state.sending, isFalse);
      expect(cubit.state.messages.map((m) => m.id), ['newest', 'sent-1']);
    });

    test('после сбоя отправки sending снова false — можно повторить', () async {
      final repo = _Repo([
        [_msg('newest', t2)],
      ]);
      final cubit = ChatCubit(repo, 'c1', 'u1');
      addTearDown(cubit.close);
      await cubit.load();

      repo.failNextSend = const NetworkFailure();
      await cubit.send('Привет');
      expect(cubit.state.sending, isFalse);
      expect(cubit.state.error, isA<NetworkFailure>());

      // Чат не «залип»: следующая отправка проходит.
      await cubit.send('Привет');
      expect(repo.sent, hasLength(2));
      expect(cubit.state.sending, isFalse);
    });
  });
}

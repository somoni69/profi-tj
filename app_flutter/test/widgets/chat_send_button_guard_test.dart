import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/network/paged.dart' as paged;
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';

import '../helpers/harness.dart';

/// Чат с репозиторием, который держит отправку «в полёте».
class _GatedChatRepository implements ChatRepository {
  Completer<ChatMessage>? gate;
  int sendCalls = 0;

  @override
  Future<paged.Page<ChatMessage>> messages(String chatId, {int page = 1}) async =>
      paged.Page(
        items: [
          ChatMessage(
            id: 'm1',
            senderId: 'spec-1',
            body: 'Здравствуйте!',
            createdAt: DateTime.utc(2026, 12, 18, 12),
          ),
        ],
      );

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) async {
    sendCalls++;
    final pending = gate;
    if (pending != null) return pending.future;
    return ChatMessage(
      id: 'sent-1',
      senderId: 'u1',
      body: body,
      createdAt: DateTime.utc(2026, 12, 18, 12, 1),
    );
  }

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) =>
      throw UnimplementedError();

  @override
  Future<ChatThread?> threadForOrder(String orderId, {String? specialistId}) =>
      throw UnimplementedError();

  @override
  Future<paged.Page<ChatThread>> threads({int page = 1}) =>
      throw UnimplementedError();
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('пока сообщение уходит, кнопка «Отправить» заблокирована', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    final repo = _GatedChatRepository();
    await getIt.unregister<ChatRepository>();
    getIt.registerSingleton<ChatRepository>(repo);

    await tester.pumpWidget(
      wrapWithL10n(const ChatPage(chatId: 'chat-1', title: 'Фирдавс')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    final sendButton = find.byKey(const Key('chat_send_button'));
    expect(sendButton, findsOneWidget);
    expect(
      tester.widget<LiquidGlassFab>(sendButton).enabled,
      isTrue,
      reason: 'до отправки кнопка активна',
    );

    // Отправка «в полёте»: репозиторий отвечает только по команде теста.
    final gate = Completer<ChatMessage>();
    repo.gate = gate;
    await tester.enterText(find.byKey(const Key('chat_input_field')), 'Привет');
    await tester.tap(sendButton);
    await tester.pump();

    expect(repo.sendCalls, 1);
    expect(
      tester.widget<LiquidGlassFab>(sendButton).enabled,
      isFalse,
      reason: 'во время отправки кнопка заблокирована',
    );

    // Повторный тап по заблокированной кнопке ничего не отправляет.
    await tester.tap(sendButton, warnIfMissed: false);
    await tester.pump();
    expect(repo.sendCalls, 1);

    gate.complete(
      ChatMessage(
        id: 'sent-1',
        senderId: 'u1',
        body: 'Привет',
        createdAt: DateTime.utc(2026, 12, 18, 12, 1),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(
      tester.widget<LiquidGlassFab>(sendButton).enabled,
      isTrue,
      reason: 'после отправки кнопка снова активна',
    );
  });
}

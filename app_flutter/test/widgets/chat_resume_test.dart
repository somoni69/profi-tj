import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/l10n/l10n.dart';
import 'package:profi_tj/core/network/paged.dart' as paged;
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';

import '../helpers/harness.dart';

/// Считает вызовы messages(), остальное отдаёт demo-репозиторию.
class _CountingChatRepository implements ChatRepository {
  _CountingChatRepository(this._inner);

  final ChatRepository _inner;
  final List<int> messagePages = [];

  @override
  Future<paged.Page<ChatMessage>> messages(String chatId, {int page = 1}) {
    messagePages.add(page);
    return _inner.messages(chatId, page: page);
  }

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) => _inner.send(chatId, body, attachmentPath: attachmentPath);

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) =>
      _inner.openWithSpecialist(specialistId);

  @override
  Future<ChatThread?> threadForOrder(String orderId, {String? specialistId}) =>
      _inner.threadForOrder(orderId, specialistId: specialistId);

  @override
  Future<paged.Page<ChatThread>> threads({int page = 1}) =>
      _inner.threads(page: page);
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('возврат в приложение запрашивает свежую страницу сообщений', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    final counting = _CountingChatRepository(getIt<ChatRepository>());
    await getIt.unregister<ChatRepository>();
    getIt.registerSingleton<ChatRepository>(counting);

    await tester.pumpWidget(
      wrapWithL10n(const ChatPage(chatId: 'chat-1', title: 'Фирдавс')),
    );
    await tester.pumpAndSettle();

    expect(counting.messagePages, [1]);
    expect(
      find.text('Здравствуйте! Могу приехать сегодня после 18:00.'),
      findsOneWidget,
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(counting.messagePages, [1, 1]);
  });

  testWidgets('открытый чат сам подтягивает новые сообщения', (tester) async {
    await setupDemoDependencies();
    await loginDemo();
    final counting = _CountingChatRepository(getIt<ChatRepository>());
    await getIt.unregister<ChatRepository>();
    getIt.registerSingleton<ChatRepository>(counting);

    await tester.pumpWidget(
      wrapWithL10n(const ChatPage(chatId: 'chat-1', title: 'Фирдавс')),
    );
    await tester.pumpAndSettle();
    expect(counting.messagePages, [1]);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();

    expect(counting.messagePages, [1, 1]);
  });

  testWidgets('ChatNotOpenFailure — отдельная фраза, не текст про контакты', (
    tester,
  ) async {
    late String message;
    await tester.pumpWidget(
      wrapWithL10n(
        Builder(
          builder: (context) {
            message = const ChatNotOpenFailure().localized(context.l10n);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(message, 'Написать можно, когда мастер откликнется на ваш заказ');
  });
}

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/demo/demo_store.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/paged.dart' as paged;
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chat_page.dart';

import '../helpers/harness.dart';

/// Репозиторий с готовыми сообщениями: текст, фото без подписи, фото с подписью.
class _StubChatRepository implements ChatRepository {
  _StubChatRepository(this._messages);

  final List<ChatMessage> _messages;

  @override
  Future<paged.Page<ChatMessage>> messages(String chatId, {int page = 1}) async =>
      paged.Page(items: _messages, currentPage: page, hasMore: false);

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) => throw UnimplementedError();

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

  testWidgets('пузыри с фото: картинка, подпись и кнопка вложения', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();
    final myId = getIt<DemoStore>().currentUser!.id;

    final now = DateTime.utc(2026, 12, 14, 12);
    final stub = _StubChatRepository([
      ChatMessage(
        id: 'm1',
        senderId: 'spec-1',
        body: 'Здравствуйте!',
        createdAt: now,
      ),
      ChatMessage(
        id: 'm2',
        senderId: 'spec-1',
        body: '',
        attachmentUrl: 'https://cdn.example/chat/photo.jpg',
        createdAt: now.add(const Duration(minutes: 1)),
      ),
      ChatMessage(
        id: 'm3',
        senderId: myId,
        body: 'вот подпись',
        attachmentUrl: 'https://cdn.example/chat/photo2.jpg',
        createdAt: now.add(const Duration(minutes: 2)),
      ),
    ]);
    await getIt.unregister<ChatRepository>();
    getIt.registerSingleton<ChatRepository>(stub);

    await tester.pumpWidget(
      wrapWithL10n(const ChatPage(chatId: 'chat-1', title: 'Фирдавс')),
    );
    // Без pumpAndSettle: у CachedNetworkImage плейсхолдер анимируется
    // бесконечно, settle бы висел до таймаута.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Здравствуйте!'), findsOneWidget);
    expect(find.byType(CachedNetworkImage), findsNWidgets(2));
    final imageUrls = tester
        .widgetList<CachedNetworkImage>(find.byType(CachedNetworkImage))
        .map((w) => w.imageUrl)
        .toList();
    expect(
      imageUrls,
      containsAll([
        'https://cdn.example/chat/photo.jpg',
        'https://cdn.example/chat/photo2.jpg',
      ]),
    );
    expect(find.text('вот подпись'), findsOneWidget);
    expect(find.byKey(const Key('chat_attach_button')), findsOneWidget);
    expect(find.byKey(const Key('chat_send_button')), findsOneWidget);
  });
}

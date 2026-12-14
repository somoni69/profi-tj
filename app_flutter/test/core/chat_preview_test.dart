import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/demo/demo_store.dart';
import 'package:profi_tj/core/l10n/gen/app_localizations_ru.dart';
import 'package:profi_tj/core/l10n/gen/app_localizations_tg.dart';
import 'package:profi_tj/features/chat/data/repositories/demo_chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/chat/presentation/pages/chats_page.dart';

ChatThread _thread({
  String? body,
  bool hasAttachment = false,
  String orderTitle = 'Починить кран',
}) => ChatThread(
  id: 'chat-1',
  orderId: 'order-1',
  orderTitle: orderTitle,
  interlocutorId: 'spec-1',
  interlocutorName: 'Фирдавс',
  lastMessageBody: body,
  lastMessageHasAttachment: hasAttachment,
);

void main() {
  group('chatThreadPreview', () {
    test('фото без подписи (легаси-«Фото») — локализованное слово', () {
      final thread = _thread(body: 'Фото', hasAttachment: true);

      expect(chatThreadPreview(thread, AppL10nRu()), 'Фото');
      expect(chatThreadPreview(thread, AppL10nTg()), 'Акс');
    });

    test('фото без подписи (пустой body) — локализованное слово', () {
      final thread = _thread(body: '', hasAttachment: true);

      expect(chatThreadPreview(thread, AppL10nTg()), 'Акс');
    });

    test('подпись к фото выигрывает у плейсхолдера', () {
      final thread = _thread(body: 'вот фото работы', hasAttachment: true);

      expect(chatThreadPreview(thread, AppL10nTg()), 'вот фото работы');
    });

    test('без флага — прежняя семантика: body ?? заголовок заказа', () {
      expect(
        chatThreadPreview(_thread(body: 'Приеду завтра'), AppL10nRu()),
        'Приеду завтра',
      );
      expect(
        chatThreadPreview(_thread(), AppL10nRu()),
        'Починить кран',
      );
    });
  });

  group('demo-путь превью', () {
    test('фото без подписи ставит флаг на треде', () async {
      final store = DemoStore()..login('+992901234567');
      final repo = DemoChatRepository(store);

      await repo.send('chat-1', '', attachmentPath: '/tmp/photo.jpg');

      final thread = store.threads.firstWhere((t) => t.id == 'chat-1');
      expect(thread.lastMessageHasAttachment, isTrue);
      expect(chatThreadPreview(thread, AppL10nTg()), 'Акс');
    });
  });
}

import 'package:flutter/widgets.dart' hide Page;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/chat/domain/chat_repository.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/orders/presentation/pages/order_details_page.dart';

import '../helpers/harness.dart';

/// Чат-репозиторий из провайдера: тред по заказу всегда есть.
class _ProviderChatRepository implements ChatRepository {
  @override
  Future<ChatThread?> threadForOrder(
    String orderId, {
    String? specialistId,
  }) async => ChatThread(
    id: 'chat-from-provider',
    orderId: orderId,
    orderTitle: 'Заказ',
    interlocutorId: 'spec-1',
    interlocutorName: 'Мастер из провайдера',
  );

  @override
  Future<Page<ChatThread>> threads({int page = 1}) =>
      throw UnimplementedError();

  @override
  Future<Page<ChatMessage>> messages(String chatId, {int page = 1}) =>
      throw UnimplementedError();

  @override
  Future<ChatMessage> send(
    String chatId,
    String body, {
    String? attachmentPath,
  }) => throw UnimplementedError();

  @override
  Future<ChatThread> openWithSpecialist(String specialistId) =>
      throw UnimplementedError();
}

void main() {
  tearDown(tearDownDependencies);

  testWidgets('чат-репозиторий берётся из провайдера, а не из глобального DI', (
    tester,
  ) async {
    await setupDemoDependencies();
    await loginDemo();

    // В demo по заказу order-101 треда нет — кнопки «Написать» не будет.
    // С провайдером репозиторий другой, и действие появляется.
    await tester.pumpWidget(
      RepositoryProvider<ChatRepository>.value(
        value: _ProviderChatRepository(),
        child: wrapWithL10n(const OrderDetailsPage(orderId: 'order-101')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('order_chat_button')), findsOneWidget);
    expect(find.text('Написать'), findsOneWidget);
  });
}

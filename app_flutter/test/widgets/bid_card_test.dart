import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/presentation/widgets/bid_card.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';

import '../helpers/harness.dart';

void main() {
  Bid makeBid({BidStatus status = BidStatus.sent, String? phone}) => Bid(
        id: 'bid-1',
        orderId: 'order-1',
        message: 'Сделаю за день',
        status: status,
        specialistPhone: phone,
        specialist: const SpecialistCard(id: 'spec-1', name: 'Фирдавс'),
        createdAt: DateTime(2026, 11, 19),
      );

  testWidgets('до обмена: кнопка «Открыть контакты», телефона нет', (tester) async {
    var opened = false;
    await tester.pumpWidget(wrapWithL10n(Scaffold(
      body: BidCardWidget(bid: makeBid(), onOpenContact: () => opened = true),
    )));

    expect(find.byKey(const Key('open_contact_bid-1')), findsOneWidget);
    expect(find.byKey(const Key('bid_phone_bid-1')), findsNothing);

    await tester.tap(find.byKey(const Key('open_contact_bid-1')));
    expect(opened, isTrue);
  });

  testWidgets('после обмена: телефон и «Позвонить», кнопки открытия нет', (tester) async {
    await tester.pumpWidget(wrapWithL10n(Scaffold(
      body: BidCardWidget(
        bid: makeBid(status: BidStatus.contactsExchanged, phone: '+992901112233'),
        onOpenContact: () {},
      ),
    )));

    expect(find.byKey(const Key('bid_phone_bid-1')), findsOneWidget);
    expect(find.text('+992901112233'), findsOneWidget);
    expect(find.byKey(const Key('call_bid_bid-1')), findsOneWidget);
    expect(find.byKey(const Key('open_contact_bid-1')), findsNothing);
  });

  testWidgets('принятый отклик показывает телефон мастера', (tester) async {
    await tester.pumpWidget(wrapWithL10n(Scaffold(
      body: BidCardWidget(
        bid: makeBid(status: BidStatus.accepted, phone: '+992901112233'),
      ),
    )));

    expect(find.text('+992901112233'), findsOneWidget);
    expect(find.byKey(const Key('call_bid_bid-1')), findsOneWidget);
  });

  testWidgets('refunded отклик телефон не показывает', (tester) async {
    await tester.pumpWidget(wrapWithL10n(Scaffold(
      body: BidCardWidget(
        bid: makeBid(status: BidStatus.refunded, phone: '+992901112233'),
      ),
    )));

    expect(find.byKey(const Key('bid_phone_bid-1')), findsNothing);
  });
}
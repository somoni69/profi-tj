import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'package:profi_tj/core/l10n/l10n.dart';

import '../helpers/harness.dart';

void main() {
  testWidgets('422: на экране текст поля, а не английский message', (tester) async {
    const failure = ValidationFailure(
      message: 'The given data was invalid.',
      errors: {
        'bid_id': ['Недостаточно средств на кошельке мастера'],
      },
    );
    late String shown;
    await tester.pumpWidget(
      wrapWithL10n(
        Builder(
          builder: (context) {
            shown = failure.localized(context.l10n);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(shown, 'Недостаточно средств на кошельке мастера');
  });

  testWidgets('422 без errors падает на message, пустой — на общую фразу', (
    tester,
  ) async {
    late String fromMessage;
    late String generic;
    await tester.pumpWidget(
      wrapWithL10n(
        Builder(
          builder: (context) {
            fromMessage = const ValidationFailure(
              message: '  Номер уже занят  ',
            ).localized(context.l10n);
            generic = const ValidationFailure().localized(context.l10n);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(fromMessage, 'Номер уже занят');
    expect(generic, 'Проверьте введённые данные');
  });

  testWidgets('403 и 409: сохраняется текст сервера, без него — своя фраза', (
    tester,
  ) async {
    late String forbidden;
    late String forbiddenGeneric;
    late String conflict;
    late String conflictGeneric;
    await tester.pumpWidget(
      wrapWithL10n(
        Builder(
          builder: (context) {
            final l10n = context.l10n;
            forbidden = const ForbiddenFailure(
              message: '  Аккаунт заблокирован.  ',
            ).localized(l10n);
            forbiddenGeneric = const ForbiddenFailure().localized(l10n);
            conflict = const ConflictFailure(
              message: 'Заказ уже отменён.',
            ).localized(l10n);
            conflictGeneric = const ConflictFailure().localized(l10n);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(forbidden, 'Аккаунт заблокирован.');
    expect(forbiddenGeneric, 'Это действие вам недоступно');
    expect(conflict, 'Заказ уже отменён.');
    expect(conflictGeneric, 'Это уже сделано. Обновите экран.');
  });

  testWidgets('годы, заказы и отклики склоняются', (tester) async {
    late String oneYear;
    late String fewYears;
    late String manyYears;
    late String oneBid;
    late String manyBids;
    late String oneOrder;
    await tester.pumpWidget(
      wrapWithL10n(
        Builder(
          builder: (context) {
            final l10n = context.l10n;
            oneYear = l10n.experienceYears(1);
            fewYears = l10n.experienceYears(2);
            manyYears = l10n.experienceYears(5);
            oneBid = l10n.bidsCount(1);
            manyBids = l10n.bidsCount(11);
            oneOrder = l10n.completedOrders(21);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(oneYear, 'Опыт 1 год');
    expect(fewYears, 'Опыт 2 года');
    expect(manyYears, 'Опыт 5 лет');
    expect(oneBid, '1 отклик');
    expect(manyBids, '11 откликов');
    expect(oneOrder, 'Выполнен 21 заказ');
  });
}

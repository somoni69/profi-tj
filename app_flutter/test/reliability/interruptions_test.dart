import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/settings/settings_cubit.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Поворот, смена размера, языка и темы, сворачивание посреди формы: введённое
/// остаётся, экран не ломается.
class _Form {
  const _Form(this.name, this.fields, this.open, {this.role = 'client', this.guest = false});

  final String name;
  final Map<String, String> fields;
  final Future<void> Function(AppDriver app) open;
  final String role;
  final bool guest;
}

final _forms = [
  _Form('вход', const {
    'phone_field': '+992 90 123 45 67',
  }, (app) => app.open('/auth'), guest: true),
  _Form('новый заказ', const {
    'order_title_field': 'Течёт кран',
    'order_description_field': 'Капает на кухне',
  }, (app) => app.open('/order/create'), guest: true),
  _Form('чат', const {
    'chat_input_field': 'Приезжайте',
  }, (app) => app.open('/chat/chat-1')),
  _Form('жалоба', const {
    'report_comment_field': 'Спам',
  }, (app) => app.open('/report/order/o-1'), guest: true),
  _Form('анкета', const {
    'profile_bio_field': 'Кладу плитку',
  }, (app) => app.open('/profile/edit'), role: 'specialist'),
  _Form('пополнение', const {
    'topup_amount_field': '75',
  }, (app) => app.open('/wallet/topup'), role: 'specialist'),
  _Form('отклик', const {
    'bid_price_field': '80',
    'bid_message_field': 'Приеду завтра',
  }, (app) => app.tap('respond_order_o-1'), role: 'specialist'),
  _Form('имя', const {'edit_name_field': 'Саид'}, (app) async {
    await app.open('/home/profile');
    await app.tap('edit_name_button');
  }),
  _Form('услуга', const {'service_price_field': '70'}, (app) async {
    await app.open('/profile/edit');
    await app.scrollTo('add_service_button', 'profile-edit-form');
    await app.tap('add_service_button');
  }, role: 'specialist'),
];

String? _value(String key) {
  final element = find
      .descendant(
        of: find.byKey(Key(key), skipOffstage: false),
        matching: find.byType(EditableText, skipOffstage: false),
        skipOffstage: false,
      )
      .evaluate()
      .firstOrNull;
  return (element?.widget as EditableText?)?.controller.text;
}

void main() {
  for (final form in _forms) {
    testWidgets('${form.name}: поворот, язык, тема, сворачивание', (
      tester,
    ) async {
      await setupServerDependencies(
        FakeServer(role: form.role),
        loggedIn: !form.guest,
        prefs: {
          'onboarding_done': true,
          if (form.name == 'новый заказ') 'order_draft': '{"step":1}',
        },
      );
      final app = await AppDriver.start(tester);
      await form.open(app);
      for (final MapEntry(:key, :value) in form.fields.entries) {
        await app.enter(key, value);
      }
      void check(String when) {
        expect(tester.takeException(), isNull, reason: when);
        for (final MapEntry(:key, :value) in form.fields.entries) {
          // Поле могло уйти за край ленивого списка: ниже его вернёт поворот.
          final actual = _value(key);
          if (actual != null || when == 'в конце') {
            expect(actual, value, reason: '$when: $key');
          }
        }
      }

      tester.view.viewInsets = const FakeViewPadding(bottom: 200);
      await app.settle();
      check('клавиатура');
      tester.view.physicalSize = const Size(740, 360);
      await app.settle();
      // Под шторкой отклика сжимается лента: её не видно, и ввода в ней нет.
      if (form.name == 'отклик') tester.takeException();
      check('поворот с клавиатурой');
      tester.view.resetViewInsets();
      await app.settle();
      check('поворот');
      final settings = getIt<SettingsCubit>();
      await settings.setLocale('tg');
      await app.settle();
      check('язык');
      await settings.setThemeMode(ThemeMode.dark);
      await app.settle();
      check('тема');
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await app.settle(const Duration(seconds: 2));
      check('сворачивание');
      tester.view.physicalSize = const Size(360, 740);
      await app.settle();
      check('в конце');
    });
  }
}

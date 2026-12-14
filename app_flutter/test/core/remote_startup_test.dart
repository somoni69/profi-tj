import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/push/push_registration_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Стартовая сборка DI не должна падать ни в одном режиме.
///
/// Обычный прогон (без --dart-define) идёт в demo-режиме: сервиса
/// push-регистрации нет. С `--dart-define=API_URL=https://...`
/// включается remote-ветка: configureDependencies обязан завершиться
/// и при отсутствии Firebase-конфига (провайдер деградирует в заглушку
/// по таймауту/ошибке инициализации, а не висит и не бросает).
void main() {
  tearDown(() async {
    await getIt.reset();
  });

  test('configureDependencies завершается, push-сервис — только в remote', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await configureDependencies(
      prefs: prefs,
      tokenStorage: InMemoryTokenStorage(),
    );

    if (isDemoMode) {
      expect(getIt.isRegistered<PushRegistrationService>(), isFalse);
    } else {
      expect(getIt.isRegistered<PushRegistrationService>(), isTrue);
    }
  });
}

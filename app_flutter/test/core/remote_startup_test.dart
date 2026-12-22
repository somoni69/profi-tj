import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/token_storage.dart';
import 'package:profi_tj/core/push/push_registration_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Стартовая сборка боевого DI не должна падать и без Firebase-конфига:
/// провайдер push деградирует в заглушку, а не висит и не бросает.
void main() {
  tearDown(() async {
    await getIt.reset();
  });

  test('configureDependencies завершается, push-сервис зарегистрирован', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await configureDependencies(
      prefs: prefs,
      tokenStorage: InMemoryTokenStorage(),
    );

    expect(getIt.isRegistered<PushRegistrationService>(), isTrue);
  });
}

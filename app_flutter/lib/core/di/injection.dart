import 'dart:async' show unawaited;

import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/repositories/demo_auth_repository.dart';
import '../../features/auth/data/repositories/remote_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/catalog/data/repositories/demo_catalog_repository.dart';
import '../../features/catalog/data/repositories/remote_catalog_repository.dart';
import '../../features/catalog/domain/catalog_repository.dart';
import '../../features/chat/data/repositories/demo_chat_repository.dart';
import '../../features/chat/data/repositories/remote_chat_repository.dart';
import '../../features/chat/domain/chat_repository.dart';
import '../../features/orders/data/pending_bids_viewed.dart';
import '../../features/orders/data/repositories/demo_orders_repository.dart';
import '../../features/orders/data/repositories/remote_orders_repository.dart';
import '../../features/orders/domain/orders_repository.dart';
import '../../features/profile/data/repositories/demo_reports_repository.dart';
import '../../features/profile/data/repositories/remote_reports_repository.dart';
import '../../features/profile/domain/reports_repository.dart';
import '../../features/specialist/data/repositories/demo_specialist_repository.dart';
import '../../features/specialist/data/repositories/remote_specialist_repository.dart';
import '../../features/specialist/domain/specialist_repository.dart';
import '../../features/verification/data/repositories/demo_verification_repository.dart';
import '../../features/verification/data/repositories/remote_verification_repository.dart';
import '../../features/verification/domain/verification_repository.dart';
import '../../features/wallet/data/repositories/demo_wallet_repository.dart';
import '../../features/wallet/data/repositories/remote_wallet_repository.dart';
import '../../features/wallet/domain/wallet_repository.dart';
import '../demo/demo_store.dart';
import '../network/api_client.dart';
import '../network/offline_cache.dart';
import '../network/session_events.dart';
import '../network/token_storage.dart';
import '../push/push_registration_service.dart';
import '../push/push_token_provider.dart';
import '../settings/settings_cubit.dart';
import '../utils/image_picker_service.dart';

final getIt = GetIt.instance;

/// Реальный API включается: flutter run/build --dart-define=API_URL=https://...
const String apiUrl = String.fromEnvironment('API_URL');

/// Без API_URL приложение работает на demo-репозиториях (данные как в сидере).
bool get isDemoMode => apiUrl.isEmpty;

Future<void> configureDependencies({
  SharedPreferences? prefs,
  TokenStorage? tokenStorage,
}) async {
  await getIt.reset();

  final sp = prefs ?? await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(sp);
  // Офлайн-очередь отметок просмотра откликов: нужна в обоих режимах
  // (demo-репозиторий отметку тоже может не доставить — сессия гостя).
  getIt.registerSingleton<PendingBidsViewedQueue>(
    PendingBidsViewedQueue(sp),
  );
  getIt.registerSingleton<TokenStorage>(tokenStorage ?? SecureTokenStorage());
  getIt.registerSingleton<SessionEvents>(
    SessionEvents(),
    dispose: (e) => e.dispose(),
  );
  getIt.registerSingleton<LocaleProvider>(LocaleProvider());
  getIt.registerSingleton<ImagePickerService>(DeviceImagePickerService());

  final settings = SettingsCubit(sp, getIt<LocaleProvider>());
  settings.load();
  getIt.registerSingleton<SettingsCubit>(settings, dispose: (c) => c.close());

  if (isDemoMode) {
    final store = DemoStore();
    getIt.registerSingleton<DemoStore>(store);
    getIt.registerSingleton<AuthRepository>(DemoAuthRepository(store));
    getIt.registerSingleton<CatalogRepository>(DemoCatalogRepository(store));
    getIt.registerSingleton<SpecialistRepository>(
      DemoSpecialistRepository(store),
    );
    getIt.registerSingleton<OrdersRepository>(DemoOrdersRepository(store));
    getIt.registerSingleton<WalletRepository>(DemoWalletRepository(store));
    getIt.registerSingleton<ChatRepository>(DemoChatRepository(store));
    getIt.registerSingleton<VerificationRepository>(
      DemoVerificationRepository(store),
    );
    getIt.registerSingleton<ReportsRepository>(DemoReportsRepository(store));
  } else {
    final api = ApiClient(
      baseUrl: apiUrl,
      tokenStorage: getIt<TokenStorage>(),
      localeProvider: getIt<LocaleProvider>(),
      events: getIt<SessionEvents>(),
    );
    getIt.registerSingleton<ApiClient>(api);
    final cache = OfflineCache(sp);
    getIt.registerSingleton<OfflineCache>(cache);
    final catalog = RemoteCatalogRepository(api, cache);
    getIt.registerSingleton<CatalogRepository>(catalog);
    getIt.registerSingleton<AuthRepository>(RemoteAuthRepository(api));
    getIt.registerSingleton<SpecialistRepository>(
      RemoteSpecialistRepository(api),
    );
    getIt.registerSingleton<OrdersRepository>(
      RemoteOrdersRepository(api, catalog, cache),
    );
    // Push-регистрация: провайдер с настоящим Firebase — только если
    // инициализация нашла конфиг проекта, иначе заглушка без токена
    // (приложение работает, push просто нет). Сервис сам глотает сбои.
    final pushProvider = await createPushTokenProvider();
    getIt.registerSingleton<PushRegistrationService>(
      PushRegistrationService(
        provider: pushProvider,
        sendToken: (token) async {
          await api.patch(
            '/auth/fcm-token',
            body: {'fcm_token': token},
          );
        },
      ),
      dispose: (s) => s.dispose(),
    );
    getIt.registerSingleton<WalletRepository>(RemoteWalletRepository(api));
    getIt.registerSingleton<ChatRepository>(RemoteChatRepository(api));
    getIt.registerSingleton<VerificationRepository>(
      RemoteVerificationRepository(api),
    );
    getIt.registerSingleton<ReportsRepository>(RemoteReportsRepository(api));
  }

  final auth = AuthCubit(
    repository: getIt<AuthRepository>(),
    tokenStorage: getIt<TokenStorage>(),
    prefs: sp,
    events: getIt<SessionEvents>(),
    demoStore: isDemoMode ? getIt<DemoStore>() : null,
  );
  getIt.registerSingleton<AuthCubit>(auth, dispose: (c) => c.close());
  // Bootstrap не блокирует первый кадр: роутер держит splash, пока статус
  // auth = initializing (замер на TECNO: холодный старт 1257 → 960 мс).
  unawaited(auth.bootstrap());
}

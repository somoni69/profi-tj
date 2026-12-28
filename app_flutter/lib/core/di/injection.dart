import 'dart:async' show unawaited;

import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/repositories/remote_auth_repository.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/catalog/data/repositories/remote_catalog_repository.dart';
import '../../features/catalog/domain/catalog_repository.dart';
import '../../features/chat/data/repositories/remote_chat_repository.dart';
import '../../features/chat/domain/chat_repository.dart';
import '../../features/notifications/data/repositories/remote_notifications_repository.dart';
import '../../features/notifications/domain/notifications_repository.dart';
import '../../features/notifications/presentation/cubit/unread_cubit.dart';
import '../../features/orders/data/pending_bids_viewed.dart';
import '../../features/orders/data/repositories/remote_orders_repository.dart';
import '../../features/orders/domain/orders_repository.dart';
import '../../features/profile/data/repositories/remote_reports_repository.dart';
import '../../features/profile/domain/reports_repository.dart';
import '../../features/specialist/data/repositories/remote_specialist_repository.dart';
import '../../features/specialist/domain/specialist_repository.dart';
import '../../features/verification/data/kyc_files.dart';
import '../../features/verification/data/repositories/remote_verification_repository.dart';
import '../../features/verification/domain/verification_repository.dart';
import '../../features/wallet/data/repositories/remote_wallet_repository.dart';
import '../../features/wallet/domain/wallet_repository.dart';
import '../network/api_client.dart';
import '../network/offline_cache.dart';
import '../network/session_events.dart';
import '../network/token_storage.dart';
import '../push/push_message.dart';
import '../push/push_registration_service.dart';
import '../push/push_token_provider.dart';
import '../settings/settings_cubit.dart';
import '../utils/image_picker_service.dart';
import '../utils/lost_photos.dart';

final getIt = GetIt.instance;

/// Боевой API. Другой адрес: --dart-define=API_URL=https://...
const String apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://api-core-production-17f46c0a.up.railway.app',
);

Future<void> configureDependencies({
  SharedPreferences? prefs,
  TokenStorage? tokenStorage,
  // Тесты подставляют здесь свои репозитории вместо сетевых.
  void Function(GetIt getIt)? registerData,
}) async {
  await getIt.reset();

  final sp = prefs ?? await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(sp);
  // Офлайн-очередь отметок просмотра откликов.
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
  getIt.registerSingleton<LostPhotos>(LostPhotos(sp));
  getIt.registerSingleton<KycFiles>(KycFiles(sp));

  final settings = SettingsCubit(sp, getIt<LocaleProvider>());
  settings.load();
  getIt.registerSingleton<SettingsCubit>(settings, dispose: (c) => c.close());

  if (registerData != null) {
    registerData(getIt);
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
    // Инициализацию не ждём: она не должна задерживать первый кадр.
    final pushProvider = LazyPushTokenProvider(createPushTokenProvider());
    getIt.registerSingleton<PushMessageSource>(pushProvider);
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
    getIt.registerSingleton<NotificationsRepository>(
      RemoteNotificationsRepository(api),
    );
  }

  final auth = AuthCubit(
    repository: getIt<AuthRepository>(),
    tokenStorage: getIt<TokenStorage>(),
    prefs: sp,
    events: getIt<SessionEvents>(),
  );
  getIt.registerSingleton<AuthCubit>(auth, dispose: (c) => c.close());
  getIt.registerSingleton<UnreadCubit>(
    UnreadCubit(getIt<NotificationsRepository>(), getIt<ChatRepository>(), auth),
    dispose: (c) => c.close(),
  );
  // Bootstrap не блокирует первый кадр: роутер держит splash, пока статус
  // auth = initializing (замер на TECNO: холодный старт 1257 → 960 мс).
  unawaited(auth.bootstrap());
}

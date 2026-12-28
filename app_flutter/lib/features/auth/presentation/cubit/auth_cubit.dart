import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/offline_cache.dart';
import '../../../../core/network/session_events.dart';
import '../../../../core/network/token_storage.dart';
import '../../../../core/push/push_registration_service.dart';
import '../../../orders/data/order_draft_prefs.dart';
import '../../../orders/data/pending_bids_viewed.dart';
import '../../data/models/auth_models.dart';
import '../../domain/auth_repository.dart';
import '../../domain/entities.dart';

enum AuthStatus { initializing, guest, authenticated }

/// Почему человек оказался гостем, хотя сам не выходил.
enum SessionEnd { expired, blocked }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initializing,
    this.user,
    this.pendingRole,
    this.leaving = false,
    this.ended,
    this.error,
  });

  final AuthStatus status;
  final User? user;

  /// Роль, на которую переключаемся: запрос ещё идёт.
  final UserRole? pendingRole;

  /// Выход уже начат: сервер отвязывает устройство от аккаунта.
  final bool leaving;

  /// Сессию закрыл сервер. null — вышли сами или ещё не входили.
  final SessionEnd? ended;
  final Failure? error;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isGuest => !isAuthenticated;
  UserRole get role => user?.activeRole ?? UserRole.client;

  /// Мастеру доступна лента заказов только с активированной анкетой:
  /// откликаться можно после верификации паспорта (is_specialist_activated).
  bool get canBrowseOrderFeed =>
      role != UserRole.specialist || (user?.isSpecialistActivated ?? false);

  AuthState copyWith({
    AuthStatus? status,
    User? user,
    UserRole? pendingRole,
    bool? leaving,
    Failure? error,
  }) => AuthState(
    status: status ?? this.status,
    user: user ?? this.user,
    // Как и error: живёт, пока его передают явно.
    pendingRole: pendingRole,
    leaving: leaving ?? this.leaving,
    error: error,
  );

  @override
  List<Object?> get props => [
    status,
    user,
    pendingRole,
    leaving,
    ended,
    error,
  ];
}

/// Глобальная сессия: guest ↔ authenticated, переключение роли, 401 → logout.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository repository,
    required TokenStorage tokenStorage,
    required SharedPreferences prefs,
    required SessionEvents events,
  }) : _repository = repository, // ignore: prefer_initializing_formals
       _tokenStorage = tokenStorage, // ignore: prefer_initializing_formals
       _prefs = prefs, // ignore: prefer_initializing_formals
       super(const AuthState()) {
    _unauthorizedSub = events.onUnauthorized.listen(_forceLogout);
  }

  static const _userKey = 'auth_user_json';

  final AuthRepository _repository;
  final TokenStorage _tokenStorage;
  final SharedPreferences _prefs;
  late final StreamSubscription<bool> _unauthorizedSub;

  /// Растёт при входе, выходе и каждой правке профиля: ответ, запрошенный
  /// раньше, уже устарел и не должен перезаписать свежие данные.
  int _revision = 0;

  /// Профиль поднят с устройства, сервер его ещё не подтвердил.
  bool _stale = false;

  /// Прошлое удаление оборвалось без ответа: сервер мог его выполнить.
  bool _deleteUnconfirmed = false;

  /// Выход без связи не должен держать человека в аккаунте: сервер ждём
  /// недолго, локальная сессия закрывается в любом случае.
  static const _logoutTimeout = Duration(seconds: 5);

  Future<void> bootstrap() async {
    // Secure storage на части устройств читается медленно/зависает: splash
    // не должен висеть вечно. По таймауту — гость без очистки токена
    // (следующий запуск повторит чтение).
    final token = await _tokenStorage.readToken().timeout(
      const Duration(seconds: 5),
      onTimeout: () => '',
    );
    if (token == null || token.isEmpty) {
      emit(const AuthState(status: AuthStatus.guest));
      return;
    }
    // Профиль с прошлого запуска показываем сразу: на слабой сети ответ
    // /auth/me шёл бы десятки секунд, и всё это время висела бы заставка.
    final cached = _cachedUser();
    if (cached != null) {
      _stale = true;
      emit(AuthState(status: AuthStatus.authenticated, user: cached));
    }
    await _confirmSession();
  }

  /// Сверить сессию с сервером: свежий профиль, 401 закрывает сессию, обрыв
  /// связи её не трогает.
  Future<void> _confirmSession() async {
    final revision = _revision;
    try {
      var user = await _repository.me();
      user = await _syncDeviceLocale(user);
      if (isClosed || revision != _revision) return;
      _stale = false;
      _persistUser(user);
      emit(AuthState(status: AuthStatus.authenticated, user: user));
      // Сессия жива — обновляем FCM-токен на бэкенде (best-effort).
      unawaited(_registerPushToken());
    } on UnauthorizedFailure {
      if (isClosed || revision != _revision) return;
      await _clearSession(ended: state.ended ?? SessionEnd.expired);
    } on Failure {
      // Сеть/сервер недоступны — не разлогиниваем: токен остаётся.
      if (isClosed || state.status != AuthStatus.initializing) return;
      emit(const AuthState(status: AuthStatus.guest));
    }
  }

  /// Возврат в приложение: если профиль с запуска так и не подтверждён
  /// (не было сети), повторяем запрос.
  Future<void> refreshIfStale() async {
    if (!_stale || _confirming || !state.isAuthenticated) return;
    _confirming = true;
    try {
      await _confirmSession();
    } finally {
      _confirming = false;
    }
  }

  bool _confirming = false;

  /// Повреждённая запись не должна оставить человека на заставке.
  User? _cachedUser() {
    final cached = _prefs.getString(_userKey);
    if (cached == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(cached) as Map<String, dynamic>)
          .toEntity();
    } catch (_) {
      return null;
    }
  }

  Future<void> onLoggedIn(AuthSession session) async {
    _revision++;
    _stale = false;
    _deleteUnconfirmed = false;
    await _tokenStorage.writeToken(session.token);
    _persistUser(session.user);
    emit(AuthState(status: AuthStatus.authenticated, user: session.user));
    unawaited(_registerPushToken());
    // Аккаунт мог быть создан на другом языке — push пойдут на языке телефона.
    final deviceLocale = _prefs.getString('settings_locale');
    if (deviceLocale != null && deviceLocale != session.user.locale) {
      unawaited(updateLocale(deviceLocale));
    }
  }

  /// Язык на устройстве — источник для пушей. Сервер иначе хранит локаль
  /// с момента регистрации (PATCH /auth/locale).
  Future<User> _syncDeviceLocale(User user) async {
    final deviceLocale = _prefs.getString('settings_locale');
    if (deviceLocale != 'ru' && deviceLocale != 'tg') return user;
    if (deviceLocale == user.locale) return user;
    try {
      return await _repository.updateLocale(deviceLocale!);
    } on Failure {
      return user;
    }
  }

  Future<void> updateLocale(String code) async {
    if (!state.isAuthenticated) return;
    try {
      final updated = await _repository.updateLocale(code);
      if (isClosed || !state.isAuthenticated) return;
      _applyUser(updated);
    } on Failure {
      // Локальный язык уже переключён. Пуши догонят при следующем входе.
    }
  }

  /// null — имя сохранено. Ошибку показывает диалог: введённое имя остаётся
  /// в поле, его не приходится набирать заново.
  Future<Failure?> updateName(String name) async {
    if (!state.isAuthenticated) return const UnauthorizedFailure();
    try {
      final updated = await _repository.updateName(name);
      // Пока запрос летел, сессия могла закрыться: не воскрешаем её.
      if (isClosed || !state.isAuthenticated) return null;
      _applyUser(updated);
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }

  Future<void> switchRole(UserRole role) async {
    // Ответы на два переключения подряд пришли бы в любом порядке.
    if (state.user == null || state.pendingRole != null) return;
    emit(state.copyWith(pendingRole: role));
    try {
      final updated = await _repository.switchRole(role);
      if (isClosed || !state.isAuthenticated) return;
      _applyUser(updated);
    } on Failure catch (failure) {
      if (isClosed || !state.isAuthenticated) return;
      emit(state.copyWith(error: failure));
    }
  }

  /// Ответ сервера с целым профилем: он свежее всего, что запрошено раньше.
  void _applyUser(User user) {
    _revision++;
    _persistUser(user);
    emit(state.copyWith(user: user));
  }

  Future<void> logout() async {
    if (state.leaving) return;
    emit(state.copyWith(leaving: true));
    // Push-токен стираем, пока access token ещё жив (best-effort):
    // после repository.logout() серверный вызов уже не пройдёт.
    await _clearPushToken().timeout(_logoutTimeout, onTimeout: () {});
    try {
      await _repository.logout().timeout(_logoutTimeout, onTimeout: () {});
    } on Failure {
      // Локальный выход выполняем в любом случае.
    }
    await _clearSession();
  }

  /// null — аккаунт удалён, локальная сессия закрыта.
  Future<Failure?> deleteAccount() async {
    try {
      await _repository.deleteAccount();
    } on UnauthorizedFailure catch (failure) {
      // Первый запрос дошёл, а ответ потерялся: токена уже нет, потому что
      // аккаунт удалён. Говорить «войдите снова» нельзя: вход создал бы новый.
      if (!_deleteUnconfirmed) return failure;
    } on Failure catch (failure) {
      if (failure is NetworkFailure || failure is ServerFailure) {
        _deleteUnconfirmed = true;
      }
      return failure;
    }
    _deleteUnconfirmed = false;
    await _clearSession();
    return null;
  }

  void _forceLogout(bool blocked) {
    _revision++;
    _stale = false;
    _forgetPushToken();
    _tokenStorage.clear();
    _prefs.remove(_userKey);
    _clearOfflineCache();
    // Гостем уже стали по блокировке — отказ следующему запросу её не отменяет.
    emit(
      AuthState(
        status: AuthStatus.guest,
        ended: blocked || state.ended == SessionEnd.blocked
            ? SessionEnd.blocked
            : SessionEnd.expired,
      ),
    );
  }

  Future<void> _clearSession({SessionEnd? ended}) async {
    _revision++;
    _stale = false;
    _forgetPushToken();
    await _tokenStorage.clear();
    await _prefs.remove(_userKey);
    await _clearOfflineCache();
    emit(AuthState(status: AuthStatus.guest, ended: ended));
  }

  /// Регистрация FCM-токена после входа: сервис глотает все сбои.
  Future<void> _registerPushToken() async {
    if (getIt.isRegistered<PushRegistrationService>()) {
      await getIt<PushRegistrationService>().register();
    }
  }

  Future<void> _clearPushToken() async {
    if (getIt.isRegistered<PushRegistrationService>()) {
      await getIt<PushRegistrationService>().clear();
    }
  }

  void _forgetPushToken() {
    if (getIt.isRegistered<PushRegistrationService>()) {
      getIt<PushRegistrationService>().forget();
    }
  }

  /// Данные пользователя A не должны достаться пользователю B (аудит M29):
  /// офлайн-кэш ответов, очередь отметок просмотра откликов и черновик заказа.
  /// Переход гостя на вход этот метод не вызывает, поэтому черновик до публикации жив.
  Future<void> _clearOfflineCache() async {
    if (getIt.isRegistered<OfflineCache>()) {
      await getIt<OfflineCache>().clear();
    }
    if (getIt.isRegistered<PendingBidsViewedQueue>()) {
      await getIt<PendingBidsViewedQueue>().clear();
    }
    await _prefs.remove(orderDraftPrefsKey);
  }

  void _persistUser(User user) {
    final model = UserModel(
      id: user.id,
      // Телефон — ПДн: в plaintext SharedPreferences не храним (аудит L28),
      // полный номер приходит из GET /auth/me при bootstrap.
      phone: _maskPhone(user.phone ?? ''),
      name: user.name,
      avatarUrl: user.avatarUrl,
      cityId: user.cityId,
      activeRole: user.activeRole.apiValue,
      isSpecialistActivated: user.isSpecialistActivated,
      locale: user.locale,
      status: user.status,
    );
    _prefs.setString(_userKey, jsonEncode(model.toJson()));
  }

  static String _maskPhone(String phone) {
    if (phone.length < 8) return phone;
    return '${phone.substring(0, phone.length - 6)}******${phone.substring(phone.length - 2)}';
  }

  @override
  Future<void> close() async {
    await _unauthorizedSub.cancel();
    return super.close();
  }
}

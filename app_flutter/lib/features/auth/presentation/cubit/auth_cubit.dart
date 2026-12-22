import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/demo/demo_store.dart';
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

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.initializing,
    this.user,
    this.error,
  });

  final AuthStatus status;
  final User? user;
  final Failure? error;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;
  bool get isGuest => !isAuthenticated;
  UserRole get role => user?.activeRole ?? UserRole.client;

  /// Мастеру доступна лента заказов только с активированной анкетой:
  /// откликаться можно после верификации паспорта (is_specialist_activated).
  bool get canBrowseOrderFeed =>
      role != UserRole.specialist || (user?.isSpecialistActivated ?? false);

  AuthState copyWith({AuthStatus? status, User? user, Failure? error}) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        error: error,
      );

  @override
  List<Object?> get props => [status, user, error];
}

/// Глобальная сессия: guest ↔ authenticated, переключение роли, 401 → logout.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository repository,
    required TokenStorage tokenStorage,
    required SharedPreferences prefs,
    required SessionEvents events,
    DemoStore? demoStore,
  }) : _repository = repository, // ignore: prefer_initializing_formals
       _tokenStorage = tokenStorage, // ignore: prefer_initializing_formals
       _prefs = prefs, // ignore: prefer_initializing_formals
       _demoStore = demoStore, // ignore: prefer_initializing_formals
       super(const AuthState()) {
    _unauthorizedSub = events.onUnauthorized.listen((_) => _forceLogout());
  }

  static const _userKey = 'auth_user_json';

  final AuthRepository _repository;
  final TokenStorage _tokenStorage;
  final SharedPreferences _prefs;
  final DemoStore? _demoStore;
  late final StreamSubscription<void> _unauthorizedSub;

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
    try {
      User user;
      if (_demoStore != null) {
        final raw = _prefs.getString(_userKey);
        if (raw == null) {
          await _tokenStorage.clear();
          emit(const AuthState(status: AuthStatus.guest));
          return;
        }
        user = UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>)
            .toEntity();
        _demoStore.currentUser = user;
      } else {
        user = await _repository.me();
        user = await _syncDeviceLocale(user);
      }
      _persistUser(user);
      emit(AuthState(status: AuthStatus.authenticated, user: user));
      // Сессия жива — обновляем FCM-токен на бэкенде (best-effort).
      unawaited(_registerPushToken());
    } on UnauthorizedFailure {
      await _clearSession();
    } on Failure {
      // Сеть/сервер недоступны — не разлогиниваем: токен остаётся, сессию
      // поднимаем из кэша пользователя.
      final cached = _prefs.getString(_userKey);
      if (cached == null) {
        emit(const AuthState(status: AuthStatus.guest));
        return;
      }
      final user = UserModel.fromJson(
        jsonDecode(cached) as Map<String, dynamic>,
      ).toEntity();
      _demoStore?.currentUser = user;
      emit(AuthState(status: AuthStatus.authenticated, user: user));
    }
  }

  Future<void> onLoggedIn(AuthSession session) async {
    await _tokenStorage.writeToken(session.token);
    _demoStore?.currentUser = session.user;
    _persistUser(session.user);
    emit(AuthState(status: AuthStatus.authenticated, user: session.user));
    unawaited(_registerPushToken());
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
      _persistUser(updated);
      if (isClosed) return;
      emit(state.copyWith(user: updated));
    } on Failure {
      // Локальный язык уже переключён. Пуши догонят при следующем входе.
    }
  }

  Future<void> updateName(String name) async {
    if (!state.isAuthenticated) return;
    try {
      final updated = await _repository.updateName(name);
      // Пока запрос летел, сессия могла закрыться: не воскрешаем её.
      if (isClosed || !state.isAuthenticated) return;
      _persistUser(updated);
      emit(state.copyWith(user: updated));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(error: failure));
    }
  }

  Future<void> switchRole(UserRole role) async {
    final old = state.user;
    if (old == null) return;
    try {
      final updated = await _repository.switchRole(role);
      _persistUser(updated);
      emit(state.copyWith(user: updated));
    } on Failure catch (failure) {
      emit(state.copyWith(error: failure));
    }
  }

  Future<void> logout() async {
    // Push-токен стираем, пока access token ещё жив (best-effort):
    // после repository.logout() серверный вызов уже не пройдёт.
    await _clearPushToken();
    try {
      await _repository.logout();
    } on Failure {
      // Локальный выход выполняем в любом случае.
    }
    await _clearSession();
  }

  Future<bool> deleteAccount() async {
    try {
      await _repository.deleteAccount();
    } on Failure catch (failure) {
      emit(state.copyWith(error: failure));
      return false;
    }
    await _clearSession();
    return true;
  }

  void _forceLogout() {
    _tokenStorage.clear();
    _prefs.remove(_userKey);
    _demoStore?.logout();
    _clearOfflineCache();
    emit(const AuthState(status: AuthStatus.guest));
  }

  Future<void> _clearSession() async {
    await _tokenStorage.clear();
    await _prefs.remove(_userKey);
    _demoStore?.logout();
    await _clearOfflineCache();
    emit(const AuthState(status: AuthStatus.guest));
  }

  /// Регистрация FCM-токена после входа: сервис глотает все сбои,
  /// в demo-режиме не зарегистрирован вовсе.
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

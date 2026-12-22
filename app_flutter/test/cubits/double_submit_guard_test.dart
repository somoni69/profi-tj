import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/network/paged.dart';
import 'package:profi_tj/features/auth/domain/auth_repository.dart';
import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:profi_tj/features/auth/presentation/cubit/otp_cubit.dart';
import 'package:profi_tj/features/catalog/domain/catalog_repository.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/orders_repository.dart';
import 'package:profi_tj/features/orders/presentation/cubit/order_details_cubit.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/specialist_repository.dart';
import 'package:profi_tj/features/specialist/presentation/cubit/profile_edit_cubit.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/verification_repository.dart';
import 'package:profi_tj/features/verification/presentation/cubit/verification_cubit.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/wallet_repository.dart';
import 'package:profi_tj/features/wallet/presentation/cubit/wallet_cubit.dart';

import '../helpers/harness.dart';

/// Заказ-константа для заглушек.
final _order = Order(
  id: 'order-1',
  title: 'Течёт кран',
  description: 'Кран течёт',
  categoryId: 'cat-1',
  createdAt: DateTime(2026, 1, 1),
);

/// Репозиторий заказов: мутации висят на [gate], пока тест их не отпустит.
class _StubOrdersRepository implements OrdersRepository {
  Completer<void>? gate;
  int chooseCalls = 0;
  int openContactCalls = 0;
  int cancelCalls = 0;
  int completeCalls = 0;
  int leaveReviewCalls = 0;

  Future<void> _hold() async {
    final pending = gate;
    if (pending != null) await pending.future;
  }

  @override
  Future<Order> choose(String orderId, String bidId) async {
    chooseCalls++;
    await _hold();
    return _order;
  }

  @override
  Future<Bid> openContact(
    String orderId,
    String bidId, {
    required String idempotencyKey,
  }) async {
    openContactCalls++;
    await _hold();
    return Bid(
      id: bidId,
      orderId: orderId,
      message: 'Готов',
      createdAt: DateTime(2026, 1, 1),
    );
  }

  @override
  Future<Order> cancel(String orderId) async {
    cancelCalls++;
    await _hold();
    return _order;
  }

  @override
  Future<Order> complete(String orderId) async {
    completeCalls++;
    await _hold();
    return _order;
  }

  @override
  Future<void> leaveReview(
    String orderId, {
    required int rating,
    String? comment,
  }) async {
    leaveReviewCalls++;
    await _hold();
  }

  @override
  Future<Order> byId(String orderId) async => _order;

  @override
  Future<Page<Bid>> bidsForOrder(String orderId, {int page = 1}) async =>
      const Page(items: []);

  @override
  Future<int> markBidsViewed(String orderId) async => 0;

  @override
  Future<Order> create({
    required String categoryId,
    required String cityId,
    String? districtId,
    required String title,
    required String description,
    double? budget,
    String? addressText,
    DateTime? desiredDate,
    required Urgency urgency,
    List<String> photoPaths = const [],
    String? idempotencyKey,
  }) async => _order;

  @override
  Future<Bid> createBid(
    String orderId, {
    double? proposedPrice,
    required String message,
    required String idempotencyKey,
  }) async => throw UnimplementedError();

  @override
  Future<Page<Order>> feed({
    String? categoryId,
    String? cityId,
    String? districtId,
    int page = 1,
  }) async => throw UnimplementedError();

  @override
  Future<Page<Bid>> myBids({int page = 1}) async => throw UnimplementedError();

  @override
  Future<Page<Order>> myOrders({int page = 1}) async =>
      throw UnimplementedError();
}

/// Анкета мастера для заглушек.
const _card = SpecialistCard(id: 'spec-1', name: 'Фирдавс');

/// Репозиторий анкеты: сохранение висит на [gate].
class _StubSpecialistRepository implements SpecialistRepository {
  Completer<void>? gate;
  int updateCalls = 0;

  @override
  Future<SpecialistProfile> updateProfile({
    String? bio,
    int? experienceYears,
    String? cityId,
    int? serviceRadiusKm,
    bool? isAvailable,
    double? baseLatitude,
    double? baseLongitude,
  }) async {
    updateCalls++;
    final pending = gate;
    if (pending != null) await pending.future;
    return const SpecialistProfile(card: _card);
  }

  @override
  Future<SpecialistProfile> myProfile() async =>
      const SpecialistProfile(card: _card);

  @override
  Future<Page<SpecialistCard>> list({
    String? categoryId,
    String? cityId,
    String? query,
    int page = 1,
  }) async => throw UnimplementedError();

  @override
  Future<SpecialistProfile> byId(String userId) async =>
      throw UnimplementedError();

  @override
  Future<Page<Review>> reviews(String userId, {int page = 1}) async =>
      throw UnimplementedError();

  @override
  Future<ServiceItem> addService({
    required String categoryId,
    required double priceFrom,
    required String priceUnit,
    String? comment,
  }) async => throw UnimplementedError();

  @override
  Future<void> removeService(String serviceId) async =>
      throw UnimplementedError();

  @override
  Future<List<PortfolioPhoto>> addPortfolio(List<String> photoPaths) async =>
      throw UnimplementedError();

  @override
  Future<void> removePortfolio(String photoId) async =>
      throw UnimplementedError();
}

/// Репозиторий верификации: отправка паспорта висит на [gate].
class _StubVerificationRepository implements VerificationRepository {
  Completer<void>? gate;
  int submitCalls = 0;

  @override
  Future<VerificationInfo> submit({
    required String passportPhotoPath,
    required String selfiePhotoPath,
  }) async {
    submitCalls++;
    final pending = gate;
    if (pending != null) await pending.future;
    return const VerificationInfo(status: VerificationStatus.pending);
  }

  @override
  Future<VerificationInfo> status() async =>
      const VerificationInfo(status: VerificationStatus.none);
}

/// Репозиторий кошелька: пополнение висит на [gate].
class _StubWalletRepository implements WalletRepository {
  Completer<void>? gate;
  int topupCalls = 0;

  @override
  Future<TopupInvoice> topup({
    required double amount,
    required String provider,
    required String idempotencyKey,
  }) async {
    topupCalls++;
    final pending = gate;
    if (pending != null) await pending.future;
    return TopupInvoice(invoiceId: 'inv-1', amount: amount);
  }

  @override
  Future<Wallet> wallet({int page = 1}) async =>
      const Wallet(balance: 0, bonusBalance: 0);
}

/// Репозиторий OTP: отправка кода висит на [gate].
class _StubAuthRepository implements AuthRepository {
  Completer<void>? gate;
  int sendOtpCalls = 0;

  @override
  Future<OtpChallenge> sendOtp(String phone) async {
    sendOtpCalls++;
    final pending = gate;
    if (pending != null) await pending.future;
    return const OtpChallenge(
      channel: 'sms',
      expiresIn: 300,
      retryAfter: 0,
    );
  }

  @override
  Future<AuthSession> verifyOtp(String phone, String code) async =>
      throw UnimplementedError();

  @override
  Future<User> me() async => throw UnimplementedError();

  @override
  Future<User> switchRole(UserRole role) async => throw UnimplementedError();

  @override
  Future<User> updateLocale(String locale) async => throw UnimplementedError();

  @override
  Future<User> updateName(String name) async => throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<void> deleteAccount() async {}
}

void main() {
  setUp(() => setupDemoDependencies());
  tearDown(tearDownDependencies);

  group('OrderDetailsCubit: действие уже в полёте', () {
    test('choose: повторный вызов не уходит в сеть', () async {
      final repo = _StubOrdersRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      final first = cubit.choose('bid-1');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.busy, isTrue);

      final second = await cubit.choose('bid-1');
      expect(second, isFalse);
      expect(repo.chooseCalls, 1);

      gate.complete();
      await first;
      expect(cubit.state.busy, isFalse);
    });

    test('openContact: повторный вызов не уходит в сеть', () async {
      final repo = _StubOrdersRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      final first = cubit.openContact('bid-1');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.busy, isTrue);

      final second = await cubit.openContact('bid-1');
      expect(second, isFalse);
      expect(repo.openContactCalls, 1);

      gate.complete();
      await first;
    });

    test('cancel: повторный вызов не уходит в сеть', () async {
      final repo = _StubOrdersRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      final first = cubit.cancel();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.busy, isTrue);

      final second = await cubit.cancel();
      expect(second, isFalse);
      expect(repo.cancelCalls, 1);

      gate.complete();
      await first;
    });

    test('complete: повторный вызов не уходит в сеть', () async {
      final repo = _StubOrdersRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      final first = cubit.complete();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.busy, isTrue);

      final second = await cubit.complete();
      expect(second, isFalse);
      expect(repo.completeCalls, 1);

      gate.complete();
      await first;
    });

    test('leaveReview: повторный вызов не уходит в сеть', () async {
      final repo = _StubOrdersRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = OrderDetailsCubit(repo, 'order-1');
      addTearDown(cubit.close);

      final first = cubit.leaveReview(5, 'Отлично');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.busy, isTrue);

      final second = await cubit.leaveReview(5, 'Отлично');
      expect(second, isFalse);
      expect(repo.leaveReviewCalls, 1);

      gate.complete();
      await first;
    });
  });

  group('ProfileEditCubit: сохранение уже в полёте', () {
    test('повторный save не уходит в сеть', () async {
      final repo = _StubSpecialistRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = ProfileEditCubit(repo, _StubCatalogRepository());
      addTearDown(cubit.close);

      final first = cubit.save(bio: 'Сантехник');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.saving, isTrue);

      await cubit.save(bio: 'Сантехник');
      expect(repo.updateCalls, 1);

      gate.complete();
      await first;
      expect(cubit.state.saving, isFalse);
    });
  });

  group('VerificationCubit: отправка паспорта уже в полёте', () {
    test('повторный submit не уходит в сеть', () async {
      final repo = _StubVerificationRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = VerificationCubit(repo);
      addTearDown(cubit.close);
      cubit.setPassport('/tmp/passport.jpg');
      cubit.setSelfie('/tmp/selfie.jpg');

      final first = cubit.submit();
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.submitting, isTrue);

      await cubit.submit();
      expect(repo.submitCalls, 1);

      gate.complete();
      await first;
      expect(cubit.state.submitting, isFalse);
    });
  });

  group('WalletCubit: пополнение уже в полёте', () {
    test('повторный topup не уходит в сеть', () async {
      final repo = _StubWalletRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final cubit = WalletCubit(repo);
      addTearDown(cubit.close);

      final first = cubit.topup(50, 'smartpay');
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.toppingUp, isTrue);

      await cubit.topup(50, 'smartpay');
      expect(repo.topupCalls, 1);

      gate.complete();
      await first;
      expect(cubit.state.toppingUp, isFalse);
    });
  });

  group('OtpCubit: код уже отправляется', () {
    test('повторный sendCode не уходит в сеть', () async {
      final repo = _StubAuthRepository();
      final gate = Completer<void>();
      repo.gate = gate;
      final otp = OtpCubit(repo, getIt<AuthCubit>());
      addTearDown(otp.close);
      otp.phoneChanged('+992901234567');

      final first = otp.sendCode();
      await Future<void>.delayed(Duration.zero);
      expect(otp.state.sending, isTrue);

      await otp.sendCode();
      expect(repo.sendOtpCalls, 1);

      gate.complete();
      await first;
      expect(otp.state.sending, isFalse);
    });
  });
}

/// Каталог для конструктора ProfileEditCubit (в тесте не используется).
class _StubCatalogRepository implements CatalogRepository {
  @override
  Future<List<Category>> categories() async => const [];

  @override
  Future<List<City>> cities() async => const [];
}

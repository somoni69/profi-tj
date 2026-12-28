import 'package:profi_tj/features/auth/domain/entities.dart';
import 'package:profi_tj/features/catalog/domain/entities.dart';
import 'package:profi_tj/features/chat/domain/entities.dart';
import 'package:profi_tj/features/orders/domain/entities.dart';
import 'package:profi_tj/features/specialist/domain/entities.dart';
import 'package:profi_tj/features/verification/domain/entities.dart';
import 'package:profi_tj/features/wallet/domain/entities.dart';
import 'package:profi_tj/core/errors/failures.dart';
import 'demo_data.dart';

/// Мутабельное in-memory состояние demo-режима: имитирует бэкенд
/// (ledger с бонусным списанием первым, отклики, чаты, KYC).
class DemoStore {
  final List<Category> categories = DemoData.categories;
  final List<City> cities = DemoData.cities;

  User? currentUser;
  // Ленивая инициализация: первый кадр (каталог) не ждёт построения всех
  // демо-сущностей — списки строятся при первом обращении к своей фиче.
  late List<SpecialistProfile> specialists = DemoData.specialists();
  late List<Order> orders = DemoData.orders();
  late List<Bid> bids = _buildBids();
  late List<WalletTransaction> transactions = DemoData.transactions();
  late List<ChatThread> threads = DemoData.chatThreads();
  late Map<String, List<ChatMessage>> messages = DemoData.chatMessages();

  List<Bid> _buildBids() => [
        for (final b in DemoData.bids(specialists))
          if (b.status == BidStatus.accepted || b.status == BidStatus.contactsExchanged)
            b.copyWith(specialistPhone: _demoPhoneFor(b.specialist?.id ?? b.id))
          else
            b,
      ];

  double balance = 50;
  double bonusBalance = 0;
  VerificationInfo verification = const VerificationInfo();
  SpecialistProfile? mySpecialistProfile;
  final List<Map<String, String>> reports = [];

  /// Какой баланс списан за отклик (для возврата).
  /// Split списания за отклик (bonus/real) для возврата на те же балансы.
  final Map<String, ({double bonus, double real})> bidChargeSplit = {};

  int _seq = 1000;
  String _nextId(String prefix) => '$prefix-${_seq++}';

  // ---------- Auth ----------

  AuthSession login(String phone) {
    final user = DemoData.demoUser(phone);
    currentUser = user;
    return AuthSession(token: DemoData.demoToken, user: user, isNewUser: false);
  }

  User switchRole(UserRole role) {
    final user = currentUser;
    if (user == null) throw const UnauthorizedFailure();
    var updated = user.copyWith(activeRole: role);
    if (role == UserRole.specialist && !user.isSpecialistActivated) {
      updated = updated.copyWith(isSpecialistActivated: true);
      mySpecialistProfile ??= SpecialistProfile(
        card: SpecialistCard(
          id: user.id,
          name: user.name ?? '',
          cityId: user.cityId ?? 'city-dushanbe',
          cityNameRu: 'Душанбе',
          cityNameTg: 'Душанбе',
        ),
      );
    }
    currentUser = updated;
    return updated;
  }

  void logout() {
    currentUser = null;
  }

  // ---------- Orders ----------

  List<Order> myOrders() {
    final uid = currentUser?.id;
    if (uid == null) throw const UnauthorizedFailure();
    return orders.where((o) => o.clientId == uid).map(_withContactPrice).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<Order> feed({String? categoryId, String? cityId, String? districtId}) {
    final flat = flattenCategories(categories);
    final uid = currentUser?.id;
    return orders.where((o) {
      if (o.status != OrderStatus.published) return false;
      if (uid != null && o.clientId == uid) return false;
      if (cityId != null && o.cityId != cityId) return false;
      if (districtId != null && o.districtId != districtId) return false;
      if (categoryId != null) {
        final cat = flat.firstWhere((c) => c.id == categoryId);
        final ids = {cat.id, ...cat.children.map((c) => c.id)};
        if (!ids.contains(o.categoryId)) return false;
      }
      return true;
    }).map(_withContactPrice).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Order orderById(String id) => _withContactPrice(
      orders.firstWhere((o) => o.id == id, orElse: () => throw const NotFoundFailure()));

  /// contact_open_price_tjs из дерева каталога (как lead_price в remote-режиме).
  Order _withContactPrice(Order order) {
    final match = flattenCategories(categories).where((c) => c.id == order.categoryId);
    return match.isEmpty
        ? order
        : order.copyWith(categoryContactOpenPrice: match.first.contactOpenPrice);
  }

  /// Детерминированный demo-номер мастера (+99290XXXXXXX).
  String _demoPhoneFor(String id) {
    final n = id.codeUnits.fold<int>(0, (a, b) => a + b) % 10000000;
    return '+99290${n.toString().padLeft(7, '0')}';
  }

  Order publishOrder({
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
  }) {
    final user = currentUser;
    if (user == null) throw const UnauthorizedFailure();
    final flat = flattenCategories(categories);
    final cat = flat.firstWhere((c) => c.id == categoryId,
        orElse: () => throw const ValidationFailure());
    final city = cities.firstWhere((c) => c.id == cityId,
        orElse: () => throw const ValidationFailure());
    District? district;
    for (final c in cities) {
      for (final d in c.districts) {
        if (d.id == districtId) district = d;
      }
    }
    final order = Order(
      id: _nextId('order'),
      title: title,
      description: description,
      budget: budget,
      categoryId: cat.id,
      categoryNameRu: cat.nameRu,
      categoryNameTg: cat.nameTg,
      categoryLeadPrice: cat.leadPrice,
      categoryContactOpenPrice: cat.contactOpenPrice,
      cityId: city.id,
      cityNameRu: city.nameRu,
      cityNameTg: city.nameTg,
      districtId: district?.id,
      districtNameRu: district?.nameRu,
      districtNameTg: district?.nameTg,
      addressText: addressText,
      desiredDate: desiredDate,
      urgency: urgency,
      createdAt: DateTime.now(),
      clientId: user.id,
      clientName: user.name ?? '',
      attachments: [
        for (var i = 0; i < photoPaths.length; i++)
          PortfolioPhoto(id: _nextId('att'), url: photoPaths[i]),
      ],
    );
    orders = [order, ...orders];
    return order;
  }

  /// Ledger demo: бонус списывается первым, при нехватке — 402.
  Bid createBid(String orderId, {double? proposedPrice, required String message}) {
    final user = currentUser;
    if (user == null) throw const UnauthorizedFailure();
    final order = orderById(orderId);
    if (bids.any((b) => b.orderId == orderId && b.specialist?.id == user.id)) {
      throw const ValidationFailure(message: 'duplicate bid');
    }
    final lead = order.categoryLeadPrice;
    if (bonusBalance + balance < lead) throw const InsufficientBalanceFailure();
    // Бонус списывается первым, остаток — с real (как в backend ledger).
    final fromBonus = bonusBalance < lead ? bonusBalance : lead;
    final fromReal = lead - fromBonus;
    bonusBalance -= fromBonus;
    balance -= fromReal;
    if (fromBonus > 0) {
      _addTx(TransactionType.bidCharge, -fromBonus, 'bonus', bonusBalance,
          'Отклик на заказ: ${order.title}');
    }
    if (fromReal > 0) {
      _addTx(TransactionType.bidCharge, -fromReal, 'real', balance,
          'Отклик на заказ: ${order.title}');
    }
    final bid = Bid(
      id: _nextId('bid'),
      orderId: orderId,
      orderTitle: order.title,
      specialist: _cardForUser(user),
      proposedPrice: proposedPrice,
      message: message,
      paidAmount: lead,
      createdAt: DateTime.now(),
    );
    bids = [bid, ...bids];
    bidChargeSplit[bid.id] = (bonus: fromBonus, real: fromReal);
    _replaceOrder(order.copyWith(bidsCount: order.bidsCount + 1));
    _ensureThread(orderId: order.id, orderTitle: order.title,
        interlocutorId: user.id, interlocutorName: user.name ?? '');
    return bid;
  }

  List<Bid> bidsForOrder(String orderId) =>
      bids.where((b) => b.orderId == orderId).toList();

  /// Клиент подтверждает просмотр откликов (sent → viewed_by_client).
  /// Идемпотентно, только владельцу заказа — как POST /orders/{id}/bids/viewed.
  int markBidsViewed(String orderId) {
    final order = orderById(orderId);
    final uid = currentUser?.id;
    if (uid == null || order.clientId != uid) throw const NotFoundFailure();
    var marked = 0;
    final updated = <Bid>[];
    for (final b in bids) {
      if (b.orderId == orderId && b.status == BidStatus.sent) {
        updated.add(b.copyWith(status: BidStatus.viewedByClient));
        marked++;
      } else {
        updated.add(b);
      }
    }
    bids = updated;
    return marked;
  }

  List<Bid> myBids() {
    final uid = currentUser?.id;
    if (uid == null) throw const UnauthorizedFailure();
    return bids.where((b) => b.specialist?.id == uid || _myBidIds.contains(b.id)).toList();
  }

  final Set<String> _myBidIds = {'bid-304'};

  Order choose(String orderId, String bidId) {
    final order = orderById(orderId);
    final bid = bids.firstWhere((b) => b.id == bidId,
        orElse: () => throw const NotFoundFailure());
    bids = [
      for (final b in bids)
        if (b.orderId == orderId)
          b.copyWith(
              status: b.id == bidId ? BidStatus.accepted : BidStatus.rejected,
              specialistPhone: b.id == bidId
                  ? _demoPhoneFor(b.specialist?.id ?? b.id)
                  : null)
        else
          b,
    ];
    final updated = order.copyWith(
      status: OrderStatus.inProgress,
      chosenSpecialistId: bid.specialist?.id,
      clientPhone: currentUser?.phone,
    );
    _replaceOrder(updated);
    return updated;
  }

  /// Клиент открывает контакты отклика (идемпотентно). Demo-кошелёк принадлежит
  /// текущему пользователю, поэтому списание с мастера не имитируется — только
  /// статус contacts_exchanged и раскрытие телефонов.
  Bid openContact(String orderId, String bidId) {
    final order = orderById(orderId);
    final bid = bids.firstWhere((b) => b.id == bidId && b.orderId == orderId,
        orElse: () => throw const NotFoundFailure());
    if (bid.status == BidStatus.contactsExchanged || bid.status == BidStatus.accepted) {
      return bid;
    }
    final updated = bid.copyWith(
      status: BidStatus.contactsExchanged,
      specialistPhone: _demoPhoneFor(bid.specialist?.id ?? bid.id),
    );
    bids = [for (final b in bids) if (b.id == bid.id) updated else b];
    _replaceOrder(order.copyWith(clientPhone: currentUser?.phone));
    return updated;
  }

  Order complete(String orderId) {
    final order = orderById(orderId);
    final updated = order.copyWith(status: OrderStatus.completed);
    _replaceOrder(updated);
    final specialistId = order.chosenSpecialistId;
    if (specialistId != null) {
      specialists = [
        for (final s in specialists)
          if (s.card.id == specialistId)
            s.copyWith(
                card: s.card.copyWith(
                    completedOrdersCount: s.card.completedOrdersCount + 1))
          else
            s,
      ];
    }
    return updated;
  }

  /// Отмена: возврат откликов, по которым не открыты контакты (48ч правило).
  Order cancel(String orderId) {
    final order = orderById(orderId);
    for (final b in bids.where((b) => b.orderId == orderId)) {
      if (b.status == BidStatus.sent || b.status == BidStatus.viewedByClient) {
        _refundBid(b);
      }
    }
    final updated = order.copyWith(status: OrderStatus.cancelled);
    _replaceOrder(updated);
    return updated;
  }

  void _refundBid(Bid bid) {
    // Demo-кошелёк моделирует только текущего пользователя: на его баланс
    // возвращаются лишь его собственные отклики (чужие — не кредитуют).
    if (bid.specialist?.id == currentUser?.id) {
      final split = bidChargeSplit[bid.id];
      final toBonus = split?.bonus ?? bid.paidAmount;
      final toReal = split?.real ?? 0;
      if (toBonus > 0) {
        bonusBalance += toBonus;
        _addTx(TransactionType.bidRefund, toBonus, 'bonus', bonusBalance,
            'Возврат за отклик: ${bid.orderTitle ?? ''}');
      }
      if (toReal > 0) {
        balance += toReal;
        _addTx(TransactionType.bidRefund, toReal, 'real', balance,
            'Возврат за отклик: ${bid.orderTitle ?? ''}');
      }
    }
    bids = [
      for (final b in bids)
        if (b.id == bid.id) b.copyWith(status: BidStatus.refunded) else b,
    ];
  }

  void leaveReview(String orderId, {required int rating, String? comment}) {
    final order = orderById(orderId);
    final specialistId = order.chosenSpecialistId;
    if (specialistId == null) return;
    final review = Review(
      id: _nextId('rev'),
      rating: rating,
      comment: comment,
      clientName: currentUser?.name,
      createdAt: DateTime.now(),
    );
    _replaceOrder(order.copyWith(hasReview: true));
    specialists = [
      for (final s in specialists)
        if (s.card.id == specialistId)
          s.copyWith(
            reviews: [review, ...s.reviews],
            card: s.card.copyWith(
              reviewsCount: s.card.reviewsCount + 1,
              ratingAvg: ((s.card.ratingAvg * s.card.reviewsCount) + rating) /
                  (s.card.reviewsCount + 1),
            ),
          )
        else
          s,
    ];
  }

  void _replaceOrder(Order order) {
    orders = [for (final o in orders) if (o.id == order.id) order else o];
  }

  SpecialistCard _cardForUser(User user) {
    final profile = mySpecialistProfile;
    if (profile != null) return profile.card.copyWith(name: user.name ?? profile.card.name);
    return SpecialistCard(id: user.id, name: user.name ?? '', cityId: user.cityId);
  }

  // ---------- Wallet ----------

  Wallet wallet() => Wallet(
        balance: balance,
        bonusBalance: bonusBalance,
        transactions: transactions,
      );

  void _addTx(TransactionType type, double amount, String balanceType,
      double balanceAfter, String description) {
    transactions = [
      WalletTransaction(
        id: _nextId('tx'),
        type: type,
        amount: amount,
        balanceType: balanceType,
        balanceAfter: balanceAfter,
        description: description,
        createdAt: DateTime.now(),
      ),
      ...transactions,
    ];
  }

  // ---------- Specialist profile ----------

  SpecialistProfile ensureMyProfile() {
    final user = currentUser;
    if (user == null) throw const UnauthorizedFailure();
    return mySpecialistProfile ??= SpecialistProfile(
      card: SpecialistCard(
        id: user.id,
        name: user.name ?? '',
        cityId: user.cityId ?? 'city-dushanbe',
        cityNameRu: 'Душанбе',
        cityNameTg: 'Душанбе',
      ),
    );
  }

  // ---------- Chat ----------

  ChatThread _ensureThread({
    required String orderId,
    required String orderTitle,
    required String interlocutorId,
    required String interlocutorName,
  }) {
    final existing = threads.where((t) =>
        t.interlocutorId == interlocutorId && (orderId.isEmpty || t.orderId == orderId));
    if (existing.isNotEmpty) return existing.first;
    final thread = ChatThread(
      id: _nextId('chat'),
      orderId: orderId,
      orderTitle: orderTitle,
      interlocutorId: interlocutorId,
      interlocutorName: interlocutorName,
    );
    threads = [thread, ...threads];
    messages[thread.id] = [];
    return thread;
  }

  ChatThread openWithSpecialist(String specialistId) {
    final profile = specialists.firstWhere((s) => s.card.id == specialistId,
        orElse: () => throw const NotFoundFailure());
    return _ensureThread(
      orderId: '',
      orderTitle: '',
      interlocutorId: profile.card.id,
      interlocutorName: profile.card.name,
    );
  }

  /// Тред по заказу. `null` — чата ещё нет (сервер создаёт его после отклика).
  ChatThread? threadForOrder(String orderId, {String? specialistId}) {
    for (final thread in threads) {
      if (thread.orderId == orderId &&
          (specialistId == null || thread.interlocutorId == specialistId)) {
        return thread;
      }
    }
    return null;
  }

  ChatMessage sendMessage(String chatId, String body, {bool hasAttachment = false}) {
    final user = currentUser;
    if (user == null) throw const UnauthorizedFailure();
    final message = ChatMessage(
      id: _nextId('msg'),
      senderId: user.id,
      body: body,
      createdAt: DateTime.now(),
    );
    messages[chatId] = [...(messages[chatId] ?? []), message];
    threads = [
      for (final t in threads)
        if (t.id == chatId)
          t.copyWith(lastMessageBody: body, lastMessageHasAttachment: hasAttachment, lastMessageAt: message.createdAt, unreadCount: 0)
        else
          t,
    ];
    return message;
  }

  // ---------- Verification ----------

  VerificationInfo submitVerification() {
    verification = const VerificationInfo(status: VerificationStatus.pending);
    return verification;
  }
}
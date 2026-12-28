import 'package:flutter/foundation.dart';

import '../../../core/di/injection.dart';
import '../../../core/utils/idempotency_key.dart';
import '../../auth/presentation/cubit/auth_cubit.dart';
import '../domain/orders_repository.dart';

/// Незаконченный отклик: набранный текст и ключ идемпотентности.
///
/// Живёт дольше шторки. Иначе после обрыва связи мастер закрывал её, набирал
/// текст заново, и повтор уходил с новым ключом: сервер отвечал отказом на
/// отклик, который на самом деле уже принят и оплачен.
class BidDraft {
  String priceInput = '';
  String message = '';
  final IdempotencyKeyStore idempotency = IdempotencyKeyStore();
}

/// Что приложение знает об откликах текущего мастера в этом запуске.
///
/// Дополняет `Order.myBidStatus`: загруженная лента не знает об отклике,
/// отправленном после неё. Знание только утвердительное: заказ из
/// [respondedOrderIds] точно с откликом, а про остальные неизвестно. Лишних
/// запросов ради этого не делаем.
class MasterBidsSession {
  MasterBidsSession._(this._userId);

  /// Сессия привязана к репозиторию (в приложении он один) и к пользователю:
  /// черновики и отклики одного мастера не достаются другому.
  static final Expando<MasterBidsSession> _sessions = Expando();

  static MasterBidsSession current() {
    final repository = getIt<OrdersRepository>();
    final userId = getIt<AuthCubit>().state.user?.id;
    final existing = _sessions[repository];
    if (existing != null && existing._userId == userId) return existing;
    return _sessions[repository] = MasterBidsSession._(userId);
  }

  final String? _userId;
  final Map<String, BidDraft> _drafts = {};
  final ValueNotifier<Set<String>> _responded = ValueNotifier(const {});

  /// Заказы, на которые отклик точно есть.
  ValueListenable<Set<String>> get respondedOrderIds => _responded;

  /// Растёт с каждым новым откликом: «Мои отклики» по нему понимают, что
  /// список устарел.
  int get revision => _revision;
  int _revision = 0;

  BidDraft draftFor(String orderId) =>
      _drafts.putIfAbsent(orderId, BidDraft.new);

  /// Отклик принят сервером: черновик больше не нужен.
  void bidPlaced(String orderId) {
    _drafts.remove(orderId);
    _revision++;
    markResponded([orderId]);
  }

  void markResponded(Iterable<String> orderIds) {
    final known = _responded.value;
    final next = {...known, ...orderIds.where((id) => id.isNotEmpty)};
    if (next.length != known.length) _responded.value = next;
  }
}

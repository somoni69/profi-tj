import 'package:equatable/equatable.dart';

import '../../auth/domain/entities.dart';

/// Куда ведёт уведомление: из ленты и из push — по одним правилам.
class NotificationTarget extends Equatable {
  const NotificationTarget(this.path, {this.role});

  final String path;

  /// Чей это экран. null — открывается в любой роли (чат).
  final UserRole? role;

  /// `null` — открывать нечего: тип незнаком или нет нужного id.
  static NotificationTarget? of(String? type, Map<String, String> data) {
    // В push о знаке «Проверено» сервер кладёт только verification_id и
    // status, без type.
    final known = type == null && data.containsKey('verification_id')
        ? 'verification_approved'
        : type;
    return switch (known) {
      'bid_received' || 'order_expired' => _order(data, UserRole.client),
      'order_published' ||
      'bid_accepted' ||
      'contacts_exchanged' ||
      'order_completed' => _order(data, UserRole.specialist),
      // Статус отклика объясняют «Мои отклики».
      'bid_rejected' || 'order_cancelled' => const NotificationTarget(
        '/home/second',
        role: UserRole.specialist,
      ),
      'specialist_approved' ||
      'specialist_declined' => const NotificationTarget(
        '/profile/edit',
        role: UserRole.specialist,
      ),
      // Исторические уведомления об оплате ведут в раздел чатов (вкладка 2).
      'purchase_paid' ||
      'purchase_rejected' when data['kind'] == 'chat' =>
        const NotificationTarget('/home/third', role: UserRole.client),
      'purchase_paid' || 'purchase_rejected' => const NotificationTarget(
        '/home/third',
        role: UserRole.specialist,
      ),
      'verification_approved' ||
      'verification_rejected' ||
      'verification_revoked' => const NotificationTarget(
        '/verification',
        role: UserRole.specialist,
      ),
      'chat_message' => switch (_id(data['chat_id'])) {
        final id? => NotificationTarget('/chat/$id'),
        null => null,
      },
      _ => null,
    };
  }

  static NotificationTarget? _order(Map<String, String> data, UserRole role) =>
      switch (_id(data['order_id'])) {
        final id? => NotificationTarget('/order/$id', role: role),
        null => null,
      };

  static String? _id(String? raw) =>
      raw == null || raw.isEmpty ? null : Uri.encodeComponent(raw);

  @override
  List<Object?> get props => [path, role];
}

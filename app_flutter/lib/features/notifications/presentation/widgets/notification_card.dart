import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/widgets/unread_dot.dart';
import '../../domain/entities.dart';

IconData _icon(String type) => switch (type) {
  'bid_received' => Icons.handyman_outlined,
  'bid_accepted' => Icons.how_to_reg_outlined,
  'bid_rejected' => Icons.person_off_outlined,
  'contacts_exchanged' => Icons.phone_outlined,
  'order_completed' => Icons.task_alt,
  'order_cancelled' => Icons.cancel_outlined,
  'order_expired' => Icons.timer_off_outlined,
  'purchase_paid' => Icons.payments_outlined,
  'purchase_rejected' => Icons.money_off_outlined,
  'specialist_approved' => Icons.how_to_reg_outlined,
  'specialist_declined' => Icons.person_off_outlined,
  'verification_approved' => Icons.verified_user_outlined,
  'verification_rejected' || 'verification_revoked' => Icons.gpp_bad_outlined,
  _ => Icons.notifications_outlined,
};

/// Запись ленты. Непрочитанную отличают точка, жирный заголовок и плотный фон.
/// Без [onTap] (открывать нечего) это обычный текст.
class NotificationCard extends StatelessWidget {
  const NotificationCard({super.key, required this.item, this.onTap});

  final AppNotification item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final unread = item.isUnread;
    final time = DateFormat('HH:mm').format(item.createdAt.toLocal());
    final card = Card(
      color: unread ? null : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _icon(item.type),
                  size: 22,
                  color: unread ? scheme.onSurface : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: context.largeText ? null : 2,
                            overflow: context.largeText
                                ? null
                                : TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: unread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            spacing: 8,
                            children: [
                              // Точка слева: время у всех карточек стоит по
                              // одному краю.
                              if (unread) const UnreadDot(),
                              Text(time, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (item.body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: unread
                              ? scheme.onSurface
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        label: unread ? context.l10n.notificationNew : null,
        child: PressableScale(enabled: onTap != null, child: card),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities.dart';

/// Отклик мастера в деталях заказа (клиент выбирает исполнителя).
class BidCardWidget extends StatelessWidget {
  const BidCardWidget({
    super.key,
    required this.bid,
    this.onChoose,
    this.onWrite,
    this.onOpenContact,
    this.busy = false,
  });

  final Bid bid;
  final VoidCallback? onChoose;
  final VoidCallback? onWrite;
  final VoidCallback? onOpenContact;
  final bool busy;

  bool get _phoneRevealed =>
      bid.specialistPhone != null &&
      (bid.status == BidStatus.contactsExchanged || bid.status == BidStatus.accepted);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final specialist = bid.specialist;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppAvatar(
                  name: specialist?.name ?? '?',
                  url: specialist?.avatarUrl,
                  radius: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        specialist?.name ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (specialist != null)
                        RatingRow(
                          rating: specialist.ratingAvg,
                          reviewsCount: specialist.reviewsCount,
                        ),
                    ],
                  ),
                ),
                if (specialist?.isVerifiedPassport ?? false) const PassportBadge(),
              ],
            ),
            if (bid.proposedPrice != null) ...[
              const SizedBox(height: 8),
              Text(
                l10n.proposedPrice(formatMoney(bid.proposedPrice!)),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 4),
            Text(bid.message),
            const SizedBox(height: 8),
            Row(
              children: [
                // Смена статуса отклика: старый статус уходит, новый появляется.
                AnimatedSwitcher(
                  duration: AppMotion.duration(context, AppMotion.standard),
                  switchInCurve: AppMotion.enter,
                  switchOutCurve: AppMotion.exit,
                  // Чипы разной ширины не должны прыгать по центру.
                  layoutBuilder: (current, previous) => Stack(
                    alignment: Alignment.centerLeft,
                    children: [...previous, ?current],
                  ),
                  child: Chip(
                    key: ValueKey(bid.status),
                    label: Text(bidStatusLabel(l10n, bid.status)),
                  ),
                ),
                const Spacer(),
                Text(
                  formatDate(bid.createdAt, Localizations.localeOf(context).languageCode),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            if (_phoneRevealed) ...[
              const SizedBox(height: 12),
              // Контакты открылись — телефон появляется мягко, без скачка.
              FadeSlideIn(
                child: Row(
                  children: [
                    const Icon(Icons.phone_outlined, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bid.specialistPhone!,
                        key: Key('bid_phone_${bid.id}'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    FilledButton.icon(
                      key: Key('call_bid_${bid.id}'),
                      onPressed: () => callPhone(context, bid.specialistPhone!),
                      icon: const Icon(Icons.call, size: 18),
                      label: Text(l10n.callAction),
                    ),
                  ],
                ),
              ),
            ],
            if (onOpenContact != null && !_phoneRevealed) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: Key('open_contact_${bid.id}'),
                  onPressed: busy ? null : onOpenContact,
                  icon: const Icon(Icons.lock_open_outlined, size: 18),
                  label: Text(l10n.openContactsAction),
                ),
              ),
            ],
            if (onChoose != null || onWrite != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (onChoose != null)
                    Expanded(
                      child: FilledButton(
                        key: Key('choose_bid_${bid.id}'),
                        onPressed: busy ? null : onChoose,
                        child: Text(l10n.chooseSpecialist),
                      ),
                    ),
                  if (onChoose != null && onWrite != null) const SizedBox(width: 12),
                  if (onWrite != null)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onWrite,
                        child: Text(l10n.writeMessage),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../core/utils/validators.dart';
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
    this.onOpenProfile,
    this.busy = false,
  });

  final Bid bid;
  final VoidCallback? onChoose;
  final VoidCallback? onWrite;
  final VoidCallback? onOpenContact;

  /// Анкета мастера: отзывы и работы нужны до выбора, а не после.
  final VoidCallback? onOpenProfile;
  final bool busy;

  bool get _phoneRevealed =>
      bid.specialistPhone != null &&
      (bid.status == BidStatus.contactsExchanged || bid.status == BidStatus.accepted);

  Widget _slot(bool stacked, Widget button) => stacked
      ? SizedBox(width: double.infinity, child: button)
      : Expanded(child: button);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final specialist = bid.specialist;
    final stackButtons = MediaQuery.textScalerOf(context).scale(16) > 20;
    final chooseButton = onChoose == null
        ? null
        : FilledButton(
            key: Key('choose_bid_${bid.id}'),
            onPressed: busy ? null : onChoose,
            child: Text(l10n.chooseSpecialist, textAlign: TextAlign.center),
          );
    final writeButton = onWrite == null
        ? null
        : OutlinedButton(
            key: Key('write_bid_${bid.id}'),
            onPressed: onWrite,
            child: Text(l10n.writeMessage),
          );
    final card = Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              // Отдельная остановка: иначе кнопкой становилась вся карточка
              // вместе с ценой и текстом отклика.
              container: true,
              button: onOpenProfile != null,
              child: InkWell(
              key: Key('bid_profile_${bid.id}'),
              onTap: onOpenProfile,
              borderRadius: BorderRadius.circular(12),
              // Не ниже 48: по строке мастера попадают пальцем.
              child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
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
                      WholeWordsText(
                        specialist?.name ?? '',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      // Рейтинг и бейдж переносятся, а не делят строку с
                      // именем: на 360 dp и крупном шрифте им было тесно.
                      if (specialist != null) ...[
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            RatingRow(
                              rating: specialist.ratingAvg,
                              reviewsCount: specialist.reviewsCount,
                            ),
                            if (specialist.isVerifiedPassport)
                              const PassportBadge(),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (onOpenProfile != null)
                  Icon(
                    Icons.chevron_right,
                    semanticLabel: l10n.openProfile,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
              ],
              ),
              ),
            ),
            ),
            // Своя остановка TalkBack: иначе цену и текст он читал раньше имени.
            Semantics(
              container: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bid.proposedPrice != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.proposedPrice(formatSomoni(bid.proposedPrice!)),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(bid.message),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Wrap: на 320 dp статус и дата в одну строку не помещаются.
            SizedBox(
              width: double.infinity,
              child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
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
                  child: LabelChip(
                    bidStatusLabel(l10n, bid.status),
                    key: ValueKey(bid.status),
                  ),
                ),
                Semantics(
                  container: true,
                  child: Text(
                    formatDate(bid.createdAt, Localizations.localeOf(context).languageCode),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            ),
            if (_phoneRevealed) ...[
              const SizedBox(height: 12),
              // Контакты открылись — телефон появляется мягко, без скачка.
              FadeSlideIn(
                child: PhoneRow(
                    phone: bid.specialistPhone!,
                    phoneKey: Key('bid_phone_${bid.id}'),
                    button: FilledButton.icon(
                      key: Key('call_bid_${bid.id}'),
                      // Тема растягивает кнопки на всю ширину: в Row это
                      // бесконечная ширина, и карточка с телефоном пропадала.
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      onPressed: () => callPhone(context, bid.specialistPhone!),
                      icon: const Icon(Icons.call, size: 18),
                      label: Text(l10n.callAction),
                    ),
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
              const SizedBox(height: 4),
              Semantics(
                container: true,
                child: Text(
                  l10n.openContactsHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
            if (onChoose != null || onWrite != null) ...[
              const SizedBox(height: 12),
              // Крупный шрифт: рядом кнопкам тесно, слово рвётся пополам.
              Flex(
                direction: stackButtons ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (chooseButton != null) _slot(stackButtons, chooseButton),
                  if (chooseButton != null && writeButton != null)
                    const SizedBox(width: 12, height: 12),
                  if (writeButton != null) _slot(stackButtons, writeButton),
                ],
              ),
            ],
          ],
        ),
      ),
    );
    // Новый отклик появляется с движением; уже показанные при прокрутке и
    // обновлении стоят на месте.
    return FadeSlideIn(onceId: bid.id, child: card);
  }
}

/// Телефон и кнопка звонка. При крупном шрифте кнопка уходит под номер:
/// рядом номер рвался на три строки.
class PhoneRow extends StatelessWidget {
  const PhoneRow({
    super.key,
    required this.phone,
    required this.phoneKey,
    required this.button,
  });

  final String phone;
  final Key phoneKey;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(16) > 18;
    final pretty = PhoneValidator.pretty(phone);
    final number = Semantics(
      container: true,
      child: Row(
      children: [
        const Icon(Icons.phone_outlined, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            // Рядом с кнопкой номер с пробелами не помещается в строку.
            stacked ? pretty : phone,
            key: phoneKey,
            semanticsLabel: pretty,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
      ),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [number, const SizedBox(height: 8), button],
      );
    }
    return Row(children: [Expanded(child: number), button]);
  }
}

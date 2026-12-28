import 'package:flutter/material.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/labels.dart';
import '../../domain/entities.dart';

/// Заголовок карточки: не длиннее [maxLines] строк. Крупным шрифтом виден
/// целиком: многоточие оставляло от названия одно слово.
class CardTitle extends StatelessWidget {
  const CardTitle(this.data, {super.key, this.maxLines = 2});

  final String data;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final text = WholeWordsText(
      data,
      style: Theme.of(context).textTheme.titleMedium,
    );
    if (context.largeText) return text;
    return DefaultTextStyle.merge(
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      child: text,
    );
  }
}

typedef BadgeColors = ({Color background, Color foreground});

/// Метка статуса или свойства заказа. Чип Material здесь не годится: он
/// занимает 48 по высоте, хотя рисуется на 32, и отступы вокруг двоились.
class OrderBadge extends StatelessWidget {
  const OrderBadge(this.label, {super.key, this.icon, this.colors});

  OrderBadge.order(
    BuildContext context,
    OrderStatus status, {
    super.key,
  }) : label = orderStatusLabel(context.l10n, status),
       icon = null,
       colors = _orderColors(Theme.of(context).colorScheme, status);

  OrderBadge.bid(BuildContext context, BidStatus status, {super.key})
    : label = bidStatusLabel(context.l10n, status),
      icon = null,
      colors = _bidColors(Theme.of(context).colorScheme, status);

  OrderBadge.urgency(BuildContext context, Urgency urgency, {super.key})
    : label = urgencyLabel(context.l10n, urgency),
      icon = urgency == Urgency.urgent ? Icons.bolt : null,
      colors = urgency == Urgency.urgent
          ? _attention(Theme.of(context).colorScheme)
          : null;

  final String label;
  final IconData? icon;

  /// null — нейтральная метка.
  final BadgeColors? colors;

  static BadgeColors _attention(ColorScheme scheme) => (
    background: scheme.secondaryContainer,
    foreground: scheme.onSecondaryContainer,
  );

  static BadgeColors _good(ColorScheme scheme) => (
    background: scheme.tertiaryContainer,
    foreground: scheme.onTertiaryContainer,
  );

  static BadgeColors _bad(ColorScheme scheme) => (
    background: scheme.errorContainer,
    foreground: scheme.onErrorContainer,
  );

  static BadgeColors? _orderColors(ColorScheme scheme, OrderStatus status) =>
      switch (status) {
        OrderStatus.published => null,
        OrderStatus.inProgress => _attention(scheme),
        OrderStatus.completed => _good(scheme),
        OrderStatus.cancelled => _bad(scheme),
      };

  // «Отправлен» был почти того же розового цвета, что «Отклонён».
  static BadgeColors? _bidColors(ColorScheme scheme, BidStatus status) =>
      switch (status) {
        BidStatus.sent || BidStatus.viewedByClient => null,
        BidStatus.contactsExchanged || BidStatus.accepted => _good(scheme),
        BidStatus.rejected => _bad(scheme),
        BidStatus.refunded => _attention(scheme),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final background =
        colors?.background ?? theme.colorScheme.surfaceContainerHighest;
    final foreground = colors?.foreground ?? theme.colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: WholeWordsText(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Спокойная кнопка для действия, которое повторяется в каждой карточке или
/// стоит рядом с главным: сплошная красная на экране одна.
ButtonStyle softActionStyle(
  BuildContext context, {
  Size? minimumSize,
  EdgeInsetsGeometry? padding,
}) {
  final scheme = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: scheme.primaryContainer,
    foregroundColor: scheme.onPrimaryContainer,
    minimumSize: minimumSize,
    padding: padding,
  );
}

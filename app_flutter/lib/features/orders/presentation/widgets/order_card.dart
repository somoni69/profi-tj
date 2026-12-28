import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities.dart';
import 'card_parts.dart';

/// Карточка заказа в ленте специалиста: бюджет, срочность, район.
class OrderCardWidget extends StatelessWidget {
  const OrderCardWidget({
    super.key,
    required this.order,
    this.onTap,
    this.trailing,
  });

  final Order order;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final category = locale == 'tg' && order.categoryNameTg.isNotEmpty
        ? order.categoryNameTg
        : order.categoryNameRu;
    final city = locale == 'tg' && order.cityNameTg.isNotEmpty
        ? order.cityNameTg
        : order.cityNameRu;
    final district = locale == 'tg'
        ? (order.districtNameTg ?? order.districtNameRu)
        : order.districtNameRu;
    // Появление карточки задаёт список-родитель (RevealList): здесь своя
    // анимация была бы второй поверх той же — лишнее движение.
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return PressableScale(
      child: Card(
        child: Semantics(
          button: onTap != null,
          child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(order.title),
                const SizedBox(height: 4),
                Text(
                  order.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  order.budget == null
                      ? l10n.budgetNegotiable
                      : l10n.budgetTjs(formatSomoni(order.budget!)),
                  // Суммы нет — это не цена, и выделять её нечего.
                  style: order.budget == null
                      ? theme.textTheme.titleSmall
                      : theme.textTheme.titleLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (category.isNotEmpty) OrderBadge(category),
                    OrderBadge.urgency(context, order.urgency),
                  ],
                ),
                const SizedBox(height: 12),
                // Wrap: с крупным шрифтом дата уходит вниз, а не сжимает город.
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              [city, district]
                                  .where((s) => s != null && s.isNotEmpty)
                                  .join(', '),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        formatDate(order.createdAt, locale),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(height: 16),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }
}

import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../../../../core/utils/labels.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities.dart';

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
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        order.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (order.urgency == Urgency.urgent) ...[
                      const SizedBox(width: 8),
                      Icon(Icons.bolt, color: scheme.secondary, size: 22),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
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
                      : l10n.budgetTjs(formatMoney(order.budget!)),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (category.isNotEmpty) Chip(label: Text(category)),
                    Chip(label: Text(urgencyLabel(l10n, order.urgency))),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [
                          city,
                          district,
                        ].where((s) => s != null && s.isNotEmpty).join(', '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      formatDate(order.createdAt, locale),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
                if (trailing != null) ...[
                  const SizedBox(height: 12),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

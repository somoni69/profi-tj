import 'package:flutter/material.dart';

import '../../../../core/l10n/l10n.dart';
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
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (order.urgency == Urgency.urgent)
                    Icon(
                      Icons.bolt,
                      color: Theme.of(context).colorScheme.secondary,
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                order.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (category.isNotEmpty) Chip(label: Text(category)),
                  Chip(label: Text(urgencyLabel(l10n, order.urgency))),
                  Chip(
                    label: Text(
                      order.budget == null
                          ? l10n.budgetNegotiable
                          : l10n.budgetTjs(formatMoney(order.budget!)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      [
                        city,
                        district,
                      ].where((s) => s != null && s.isNotEmpty).join(', '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    formatDate(order.createdAt, locale),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              if (trailing != null) ...[const SizedBox(height: 12), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

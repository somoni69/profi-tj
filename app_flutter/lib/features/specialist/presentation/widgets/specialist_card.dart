import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../domain/entities.dart';

class SpecialistCardWidget extends StatelessWidget {
  const SpecialistCardWidget({super.key, required this.specialist});

  final SpecialistCard specialist;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).languageCode;
    final minPrice = specialist.minPrice;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/specialist/${specialist.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(name: specialist.name, url: specialist.avatarUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(specialist.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 4),
                    RatingRow(
                      rating: specialist.ratingAvg,
                      reviewsCount: specialist.reviewsCount,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (specialist.isVerifiedPassport) const PassportBadge(),
                        Text(
                          l10n.experienceYears(specialist.experienceYears),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          locale == 'tg' ? specialist.cityNameTg : specialist.cityNameRu,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (minPrice != null)
                Text(
                  l10n.priceFrom(formatMoney(minPrice)),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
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
    final theme = Theme.of(context);
    final facts = [
      l10n.experienceYears(specialist.experienceYears),
      locale == 'tg' ? specialist.cityNameTg : specialist.cityNameRu,
    ].where((fact) => fact.isNotEmpty).join(' • ');
    return PressableScale(
      child: Card(
        child: Semantics(
          button: true,
          child: InkWell(
          onTap: () => context.push('/specialist/${specialist.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppAvatar(
                  name: specialist.name,
                  url: specialist.avatarUrl,
                  radius: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (context.largeText)
                        WholeWordsText(
                          specialist.name,
                          style: theme.textTheme.titleMedium,
                        )
                      else
                        Text(
                          specialist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                      const SizedBox(height: 4),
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
                      const SizedBox(height: 4),
                      Text(facts, style: theme.textTheme.bodySmall),
                      if (minPrice != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          l10n.priceFrom(formatSomoni(minPrice)),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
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
        ),
      ),
    );
  }
}

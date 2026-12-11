import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/l10n/l10n.dart';
import '../../../../core/widgets/common_widgets.dart';

/// Заглушка ленты заказов для мастера без активированной анкеты.
///
/// Откликаться на заказы можно только после верификации паспорта, поэтому до
/// проверки модератором лента закрыта. Вместо пустого списка — объяснение и
/// прямой переход к верификации.
class SpecialistActivationPage extends StatelessWidget {
  const SpecialistActivationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: LiquidGlassAppBar(
        title: Text(l10n.verificationTitle),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 12), child: DemoBadge()),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_user_outlined, size: 56, color: scheme.primary),
              const SizedBox(height: 12),
              Text(
                l10n.specialistFeedLockedTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.specialistFeedLockedMessage,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('specialist_activation_cta'),
                onPressed: () => context.push('/verification'),
                child: Text(l10n.specialistFeedLockedCta),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

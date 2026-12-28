import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../notifications/presentation/widgets/notifications_bell.dart';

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
        actions: const [NotificationsBell()],
      ),
      body: Center(
        // Крупный шрифт на 320×640: кнопка уходила под панель вкладок, и
        // прокрутить к ней было нельзя.
        child: SingleChildScrollView(
          primary: false,
          padding: context.largeText
              ? LiquidGlassInsets.content(
                  context,
                  base: const EdgeInsets.all(24),
                )
              : const EdgeInsets.all(24),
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
                child: Text(
                  l10n.specialistFeedLockedCta,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

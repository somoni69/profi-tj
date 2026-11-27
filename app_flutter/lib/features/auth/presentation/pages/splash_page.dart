import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/widgets/common_widgets.dart';

/// Онбординг: бренд, выбор языка, вход или гостевой режим.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..forward();

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Widget _reveal(int index, Widget child) {
    final start = (index * 0.12).clamp(0.0, 0.6).toDouble();
    final animation = CurvedAnimation(
      parent: _entrance,
      curve: Interval(start, (start + 0.55).clamp(0.0, 1.0).toDouble(),
          curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero)
            .animate(animation),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: BlocBuilder<SettingsCubit, SettingsState>(
            builder: (context, settings) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  _reveal(
                    0,
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(Icons.handyman_outlined,
                            size: 36, color: scheme.onPrimaryContainer),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _reveal(
                    1,
                    Text(
                      l10n.appName,
                      textAlign: TextAlign.center,
                      style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800, color: scheme.primary),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reveal(
                    2,
                    Text(
                      l10n.onboardingTitle,
                      textAlign: TextAlign.center,
                      style: text.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _reveal(
                    3,
                    Text(
                      l10n.onboardingSubtitle,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _reveal(
                    4,
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Chip(
                          icon: Icons.verified_user_outlined,
                          color: scheme.tertiary,
                          label: l10n.passportVerified,
                        ),
                        _Chip(
                          icon: Icons.shield_outlined,
                          color: scheme.primary,
                          label: l10n.authBenefitNoPrepay,
                        ),
                        _Chip(
                          icon: Icons.bolt_outlined,
                          color: scheme.secondary,
                          label: l10n.authBenefitFast,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Center(child: DemoBadge()),
                  const Spacer(),
                  _reveal(
                    5,
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.chooseLanguage, style: text.titleSmall),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: [
                            ButtonSegment(
                                value: 'ru', label: Text(l10n.languageRu)),
                            ButtonSegment(
                                value: 'tg', label: Text(l10n.languageTg)),
                          ],
                          selected: {settings.locale.languageCode},
                          onSelectionChanged: (selection) =>
                              getIt<SettingsCubit>().setLocale(selection.first),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: () async {
                            await getIt<SettingsCubit>().completeOnboarding();
                            if (context.mounted) context.push('/auth');
                          },
                          child: Text(l10n.loginAction),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: () async {
                            await getIt<SettingsCubit>().completeOnboarding();
                            if (context.mounted) context.go('/home/main');
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          child: Text(l10n.continueGuest),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.color, required this.label});

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: scheme.onSurface),
          ),
        ],
      ),
    );
  }
}
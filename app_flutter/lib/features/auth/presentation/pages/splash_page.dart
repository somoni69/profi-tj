import 'package:flutter/material.dart';

import '../../../../core/glass/liquid_glass.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/a11y/large_text.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/motion/app_motion.dart';
import '../cubit/auth_cubit.dart';
import '../../../../core/settings/settings_cubit.dart';

/// Онбординг: бренд, выбор языка, вход или гостевой режим.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  /// Количество блоков, появляющихся каскадом.
  static const int _blockCount = 5;

  /// Контроллер каскада: шаг между блоками + длительность одного элемента.
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: _entranceTotal,
  );

  /// Полная длительность каскада — считаем явно, чтобы не зависеть от
  /// nullable-`duration` у [AnimationController].
  static final Duration _entranceTotal =
      AppMotion.staggerStep * (_blockCount - 1) + AppMotion.revealItem;

  bool _started = false;

  /// Онбординг пройден раньше: этот экран только ждёт сессию. Роутер уводит с
  /// него сразу, но на время перехода кнопки онбординга успевали мелькнуть.
  final bool _onboarded = getIt<SettingsCubit>().state.onboardingDone;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Запускаем один раз: смена локали или темы не должна перезапускать
    // появление блоков.
    if (_started) return;
    // Под заставкой блоков не видно: каскад ждёт, пока она откроется.
    if (!AppMotion.disabled(context) && !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _started = true;
    if (AppMotion.disabled(context)) {
      // В системе отключены анимации — блоки на месте сразу.
      _entrance.value = 1.0;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  /// Появление блока каскадом: прозрачность + сдвиг на [AppMotion.blockOffsetPx].
  Widget _reveal(int index, Widget child) {
    if (AppMotion.disabled(context)) return child;

    final total = _entranceTotal.inMilliseconds;
    final startMs = index * AppMotion.staggerStep.inMilliseconds;
    final start = (startMs / total).clamp(0.0, 1.0).toDouble();
    final end = ((startMs + AppMotion.revealItem.inMilliseconds) / total)
        .clamp(0.0, 1.0)
        .toDouble();
    // Интервал блока внутри общей анимации, кривая входа — из motion-системы.
    final interval = Interval(start, end, curve: AppMotion.enter);

    return AnimatedBuilder(
      animation: _entrance,
      child: child,
      builder: (context, child) {
        final t = interval.transform(_entrance.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, AppMotion.blockOffsetPx * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // Пока bootstrap не завершён — нейтральный загрузочный экран вместо
    // онбординга: первый кадр не ждёт токен, а пользователь не видит
    // мигание кнопок для уже онборденного устройства.
    if (_onboarded ||
        context.watch<AuthCubit>().state.status == AuthStatus.initializing) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.handyman_outlined,
                    size: 36,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 24),
                const CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        // Крупный шрифт или экран 320×640: содержимое выше экрана, и кнопки
        // входа уходили за край. Помещается — стоит как раньше, без прокрутки.
        child: LayoutBuilder(
          builder: (context, viewport) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: viewport.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: BlocBuilder<SettingsCubit, SettingsState>(
                  builder: (context, settings) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox.shrink(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _reveal(
                              0,
                              Center(
                                child: Image.asset(
                                  scheme.brightness == Brightness.dark
                                      ? 'assets/brand/profi_tj_logo_dark.png'
                                      : 'assets/brand/profi_tj_logo_light.png',
                                  height: 56,
                                  semanticLabel: l10n.appName,
                                  filterQuality: FilterQuality.medium,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _reveal(
                              1,
                              Semantics(
                                header: true,
                                child: WholeWordsText(
                                  l10n.onboardingTitle,
                                  textAlign: TextAlign.center,
                                  style: text.titleLarge,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _reveal(
                              2,
                              Text(
                                l10n.onboardingSubtitle,
                                textAlign: TextAlign.center,
                                style: text.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _reveal(
                              3,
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
                                    icon: Icons.payments_outlined,
                                    color: scheme.onSurfaceVariant,
                                    label: l10n.authBenefitFast,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                        _reveal(
                          4,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.chooseLanguage, style: text.titleSmall),
                              const SizedBox(height: 8),
                              LiquidGlassSegmentedControl<String>(
                                segments: [
                                  LiquidGlassSegment(
                                    value: 'ru',
                                    title: l10n.languageRu,
                                  ),
                                  LiquidGlassSegment(
                                    value: 'tg',
                                    title: l10n.languageTg,
                                  ),
                                ],
                                selected: settings.locale.languageCode,
                                onChanged: getIt<SettingsCubit>().setLocale,
                              ),
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: () async {
                                  await getIt<SettingsCubit>()
                                      .completeOnboarding();
                                  if (context.mounted) context.push('/auth');
                                },
                                child: Text(l10n.loginAction),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: () async {
                                  await getIt<SettingsCubit>()
                                      .completeOnboarding();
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
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

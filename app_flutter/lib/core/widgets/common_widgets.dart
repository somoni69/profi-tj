import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../a11y/large_text.dart';
import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../di/injection.dart';
import '../errors/failures.dart';
import '../glass/liquid_glass.dart';
import '../l10n/l10n.dart';
import '../motion/app_motion.dart';
import '../router/session_gate.dart';

/// Что появится на месте скелетона: у него та же раскладка, и данные
/// проявляются на своих местах, а не сдвигают экран.
enum SkeletonShape {
  /// Карточки мастеров: аватар и строки. Подходит и для прочих экранов.
  people,

  /// Каталог: поле поиска и карточки со значком.
  catalog,

  /// Карточки заказов в ленте.
  orders,

  /// Короткие карточки «Мои заказы», «Мои отклики».
  tiles,

  /// Строки чатов без карточек.
  chats,

  /// Лента уведомлений: дата, карточки со значком и текстом.
  notifications,

  /// Кошелёк: два баланса, кнопка, история.
  wallet,

  /// Переписка.
  messages,

  /// Экран заказа.
  details,
}

/// Загрузка: «скелет» будущего содержимого с мягкой пульсацией вместо
/// спиннера — экран сразу похож на то, что появится.
class LoadingView extends StatefulWidget {
  const LoadingView({super.key, this.shape = SkeletonShape.people});

  final SkeletonShape shape;

  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  late final Animation<double> _opacity = _pulse.drive(
    Tween<double>(begin: 0.45, end: 1),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.disabled(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    // Полоски скелетона TalkBack не видит: экран казался пустым.
    label: context.l10n.loading,
    liveRegion: true,
    child: Align(
    // Прижат к верху: в переходе на список он съезжал в середину экрана.
    alignment: Alignment.topCenter,
    child: FadeTransition(
      opacity: _opacity,
      child: SingleChildScrollView(
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        padding: LiquidGlassInsets.content(
          context,
          base: widget.shape == SkeletonShape.chats
              ? const EdgeInsets.symmetric(vertical: 8)
              : const EdgeInsets.all(16),
        ),
        // Рисуется один раз: пульсирует слой целиком, а не каждая полоска.
        child: RepaintBoundary(child: _Skeleton(widget.shape)),
      ),
    ),
    ),
  );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton(this.shape);

  final SkeletonShape shape;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Прозрачность, а не серый из палитры: он совпадал с фоном экрана, и
    // полоски вне карточек пропадали.
    final color = scheme.onSurface.withValues(alpha: 0.09);

    Widget block({
      double? width,
      double height = 10,
      double? radius,
      Color? fill,
    }) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill ?? color,
        borderRadius: BorderRadius.circular(radius ?? height / 2),
      ),
    );
    Widget bar(double widthFactor, [double height = 10]) =>
        FractionallySizedBox(
          widthFactor: widthFactor,
          child: block(height: height),
        );
    Widget lines(List<Widget> children, {double gap = 9}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap,
      children: children,
    );
    Widget card(Widget child) =>
        Card(child: Padding(padding: const EdgeInsets.all(16), child: child));
    Widget row(Widget leading, Widget body, [Widget? trailing]) => Row(
      children: [
        leading,
        const SizedBox(width: 14),
        Expanded(child: body),
        if (trailing != null) ...[const SizedBox(width: 14), trailing],
      ],
    );
    Widget avatar(double radius) =>
        block(width: radius * 2, height: radius * 2);
    List<Widget> times(int count, Widget child) =>
        List<Widget>.filled(count, child);

    final children = switch (shape) {
      SkeletonShape.people => times(
        4,
        card(
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              avatar(28),
              const SizedBox(width: 12),
              Expanded(
                child: lines([
                  bar(0.6, 16),
                  bar(0.45),
                  bar(0.8, 14),
                  bar(0.4, 16),
                ], gap: 12),
              ),
            ],
          ),
        ),
      ),
      SkeletonShape.catalog => [
        block(height: 52, radius: 14, fill: scheme.surfaceContainerLowest),
        const SizedBox(height: 12),
        ...times(
          6,
          card(
            row(
              block(width: 44, height: 44, radius: 12),
              lines([bar(0.7, 14), bar(0.35)]),
            ),
          ),
        ),
      ],
      SkeletonShape.orders => times(
        3,
        card(
          lines([
            bar(0.75, 16),
            bar(1),
            bar(0.6),
            bar(0.5, 18),
            Row(
              spacing: 6,
              children: [
                block(width: 110, height: 32, radius: 8),
                block(width: 72, height: 32, radius: 8),
              ],
            ),
            Row(
              children: [
                block(width: 120),
                const Spacer(),
                block(width: 64),
              ],
            ),
            block(height: 48),
          ], gap: 13),
        ),
      ),
      SkeletonShape.tiles => times(
        5,
        card(
          Row(
            children: [
              Expanded(child: lines([bar(0.7, 14), bar(0.9)], gap: 12)),
              const SizedBox(width: 14),
              block(width: 56, height: 14),
            ],
          ),
        ),
      ),
      SkeletonShape.chats => times(
        7,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: row(
            avatar(24),
            lines([bar(0.5, 14), bar(0.85)]),
            block(width: 48),
          ),
        ),
      ),
      SkeletonShape.notifications => [
        Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 14),
          child: Align(
            alignment: Alignment.centerLeft,
            child: block(width: 96, height: 14),
          ),
        ),
        ...times(
          6,
          card(
            row(
              avatar(20),
              lines([bar(0.6, 14), bar(1), bar(0.7)]),
            ),
          ),
        ),
      ],
      SkeletonShape.wallet => [
        Row(
          spacing: 12,
          children: [
            for (var i = 0; i < 2; i++)
              Expanded(
                child: block(
                  height: 116,
                  radius: 16,
                  fill: scheme.surfaceContainerLowest,
                ),
              ),
          ],
        ),
        const SizedBox(height: 44),
        block(height: 52),
        const SizedBox(height: 40),
        ...times(
          4,
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: row(
              avatar(20),
              lines([bar(0.6, 14), bar(0.8)]),
              block(width: 48, height: 14),
            ),
          ),
        ),
      ],
      SkeletonShape.messages => [
        for (final (mine, width) in const [
          (false, 190.0),
          (true, 150.0),
          (false, 220.0),
          (false, 130.0),
          (true, 200.0),
        ])
          Align(
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: block(width: width, height: 56, radius: 16),
            ),
          ),
      ],
      SkeletonShape.details => [
        lines([
          bar(0.8, 22),
          Row(
            spacing: 6,
            children: [
              block(width: 104, height: 32, radius: 8),
              block(width: 72, height: 32, radius: 8),
            ],
          ),
          bar(1),
          bar(0.95),
          bar(0.6),
          const SizedBox(height: 4),
          row(block(width: 24, height: 24), lines([bar(0.6, 14)])),
        ], gap: 14),
        const SizedBox(height: 28),
        card(row(avatar(20), lines([bar(0.5, 14), bar(0.7)]))),
      ],
    };

    return Column(children: children);
  }
}

/// Общий макет «пусто / ошибка / нужен вход»: значок в тональном круге,
/// заголовок, пояснение и действие. Прокручивается, если не помещается.
class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.iconColor,
    required this.background,
    this.title,
    required this.message,
    this.action,
    this.announce = false,
  });

  /// Сказать о состоянии вслух, как только оно появилось.
  final bool announce;

  final IconData icon;
  final Color iconColor;
  final Color background;
  final String? title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final insets = MediaQuery.paddingOf(context);
    return Center(
      child: SingleChildScrollView(
        primary: false,
        // Крупный шрифт: содержимое выше экрана, и его края прятались под
        // шапкой и нижней панелью.
        padding: context.largeText
            ? EdgeInsets.fromLTRB(24, 24 + insets.top, 24, 24 + insets.bottom)
            : const EdgeInsets.all(24),
        child: FadeSlideIn(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: background,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 36, color: iconColor),
              ),
              const SizedBox(height: 16),
              Semantics(
                container: true,
                liveRegion: announce,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (title != null) ...[
                      WholeWordsText(
                        title!,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (action != null) ...[const SizedBox(height: 24), action!],
            ],
          ),
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.failure, this.onRetry});

  final Failure failure;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    // Сессии нет — повтор закончится тем же, а «Войти» стоит внизу экрана.
    final retry = SessionGate.expiredOf(context) ? null : onRetry;
    final message = _StateMessage(
      icon: Icons.cloud_off,
      iconColor: scheme.onErrorContainer,
      background: scheme.errorContainer,
      announce: true,
      title: l10n.errorTitle,
      message: failure.localized(l10n),
      action: retry == null
          ? null
          : OutlinedButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
    );
    if (onRetry == null || !isSessionFailure(failure)) return message;
    return RetryAfterLogin(onLogin: onRetry!, child: message);
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
  });

  final String message;
  final IconData icon;

  /// Что сделать дальше, если пустой экран — не конец сценария.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _StateMessage(
      icon: icon,
      iconColor: scheme.onSurfaceVariant,
      background: scheme.surfaceContainerHigh,
      message: message,
      action: action,
    );
  }
}

/// Guest-режим: телефон запрашивается только при действии (публикация/отклик).
class LoginRequiredView extends StatelessWidget {
  const LoginRequiredView({super.key, this.returnTo});

  final String? returnTo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return _StateMessage(
      icon: Icons.lock_outline,
      iconColor: scheme.onPrimaryContainer,
      background: scheme.primaryContainer,
      title: l10n.loginRequiredTitle,
      // Человек не выходил сам: говорим, почему снова просим войти.
      message: switch (getIt<AuthCubit>().state.ended) {
        final ended? => sessionEndText(l10n, ended),
        null => l10n.loginRequiredMessage,
      },
      // На закрытом экране вход уже стоит внизу, см. SessionGate.
      action: SessionGate.expiredOf(context) ? null : FilledButton(
        onPressed: () => context.push(
          '/auth${returnTo == null ? '' : '?returnTo=${Uri.encodeComponent(returnTo!)}'}',
        ),
        child: Text(l10n.loginAction),
      ),
    );
  }
}

/// Ожидание внутри кнопки или строки. Подпись кнопки в это время спрятана, и
/// без своей TalkBack читал пустую кнопку.
class BusyIndicator extends StatelessWidget {
  const BusyIndicator({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CircularProgressIndicator(
      strokeWidth: 2,
      semanticsLabel: context.l10n.loading,
    ),
  );
}

/// Чип с подписью. Штатный держит её в одной строке и обрезает: крупным
/// шрифтом от «Принимает заказы» оставалось «Принимает». Тогда рисуем такой же
/// сами, с переносом.
class LabelChip extends StatelessWidget {
  const LabelChip(this.label, {super.key, this.avatar});

  final String label;
  final Widget? avatar;

  @override
  Widget build(BuildContext context) {
    if (!context.largeText) {
      return Chip(
        avatar: avatar,
        label: Text(label),
        // Чип не нажимается: зона 48 раздвигала ряды пустотой.
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      );
    }
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: theme.chipTheme.backgroundColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: theme.chipTheme.side ?? BorderSide.none,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (avatar != null) ...[avatar!, const SizedBox(width: 8)],
          Flexible(
            child: WholeWordsText(label, style: theme.chipTheme.labelStyle),
          ),
        ],
      ),
    );
  }
}

/// Ошибка под формой: TalkBack говорит о ней сразу, а не когда до неё дойдут.
class LiveErrorText extends StatelessWidget {
  const LiveErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

/// Крестик на снимке: виден на любом фото, нажимается зоной 48.
class PhotoRemoveButton extends StatelessWidget {
  const PhotoRemoveButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    iconSize: 18,
    icon: const Icon(Icons.close),
    style: IconButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.surface,
      minimumSize: const Size.square(32),
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
    onPressed: onPressed,
  );
}

/// Буквы и портреты — украшение: имя всегда написано рядом, и TalkBack читал
/// «ФР» перед каждым «Фирдавс Раҳимов».
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({super.key, required this.name, this.radius = 24});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().split(RegExp(r'\s+')).take(2).map((w) => w[0]).join();
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: radius,
        backgroundColor: scheme.primaryContainer,
        child: Text(
          initials.toUpperCase(),
          style: TextStyle(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w700,
            fontSize: radius * 0.7,
          ),
        ),
      ),
    );
  }
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({super.key, required this.name, this.url, this.radius = 24});

  final String name;
  final String? url;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return InitialsAvatar(name: name, radius: radius);
    }
    final cachePx = _cachePixels(context, radius * 2);
    return ExcludeSemantics(
      child: ClipOval(
      child: CachedNetworkImage(
        imageUrl: url!,
        width: radius * 2,
        height: radius * 2,
        fit: BoxFit.cover,
        memCacheWidth: cachePx,
        maxWidthDiskCache: cachePx,
        placeholder: (_, _) => InitialsAvatar(name: name, radius: radius),
        errorWidget: (_, _, _) => InitialsAvatar(name: name, radius: radius),
      ),
      ),
    );
  }
}

class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.logicalWidth,
  });

  final String url;
  final BoxFit fit;

  /// Ширина слота в логических пикселях. Декодирование — в физических,
  /// иначе на слабом Android в память попадает исходный снимок.
  final int? logicalWidth;

  @override
  Widget build(BuildContext context) {
    if (url.startsWith('http')) {
      final cachePx = logicalWidth == null
          ? null
          : _cachePixels(context, logicalWidth!.toDouble());
      return CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        memCacheWidth: cachePx,
        maxWidthDiskCache: cachePx,
        placeholder: (_, _) => Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        errorWidget: (_, _, _) => Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Icon(Icons.image_not_supported_outlined),
        ),
      );
    }
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Icon(Icons.image_outlined),
    );
  }
}

int _cachePixels(BuildContext context, double logical) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  return (logical * ratio).round().clamp(1, 2048);
}

class PassportBadge extends StatelessWidget {
  const PassportBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_user,
            size: 14,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              context.l10n.passportVerified,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: scheme.onTertiaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RatingRow extends StatelessWidget {
  const RatingRow({
    super.key,
    required this.rating,
    required this.reviewsCount,
  });

  final double rating;
  final int reviewsCount;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        Icons.star,
        size: 16,
        color: Theme.of(context).colorScheme.secondary,
      ),
      const SizedBox(width: 4),
      // Отзывов нет — «0.0» читалось бы как худшая оценка.
      if (reviewsCount > 0) ...[
        Text(
          rating.toStringAsFixed(1),
          semanticsLabel: context.l10n.ratingLabel(rating.toStringAsFixed(1)),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 6),
      ],
      // Flexible: на 320 dp с крупным шрифтом строка вылезала за карточку.
      Flexible(
        child: Text(
          context.l10n.reviewsCount(reviewsCount),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Row(
      children: [
        Expanded(
          // Заголовок для TalkBack: по ним перескакивают между разделами.
          child: Semantics(
            header: true,
            child: WholeWordsText(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// Сообщение внизу экрана. [success] — действие удалось: зелёная галочка
/// «отщёлкивается» рядом с текстом. [bottomInset] — высота панели внизу экрана,
/// которую сообщение не должно закрывать. Нажатие убирает его сразу.
void showAppSnackBar(
  BuildContext context,
  String message, {
  bool success = false,
  double bottomInset = 0,
}) {
  final scheme = Theme.of(context).colorScheme;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottomInset),
        // Отступы у SnackBar работают только в «плавающем» режиме: с
        // поведением по умолчанию (fixed) Flutter бросает assert.
        behavior: SnackBarBehavior.floating,
        clipBehavior: Clip.none,
        content: GestureDetector(
          onTap: messenger.hideCurrentSnackBar,
          // Скринридер закрывает сообщение штатным жестом снекбара, а здесь
          // объявлял бы его кнопкой.
          excludeFromSemantics: true,
          child: LiquidGlassSurface(
            sigma: LiquidGlassTokens.sigma(context, LiquidGlassTokens.blurMd),
            borderRadius: BorderRadius.circular(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                if (success) ...[const _SuccessMark(), const SizedBox(width: 10)],
                Expanded(
                  child: Text(message, style: TextStyle(color: scheme.onSurface)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
}

/// Итог действия, с экрана которого человек мог уйти, не дождавшись ответа.
///
/// Берётся до запроса, пока экран на месте; сообщение появляется там, где
/// человек сейчас. Без этого заказ или документы считали отправленными, хотя
/// отправка сорвалась.
class LateNotice {
  LateNotice.of(BuildContext context)
    : _navigator = Navigator.of(context, rootNavigator: true);

  final NavigatorState _navigator;

  void done(String message) {
    if (!_navigator.mounted) return;
    showAppSnackBar(_navigator.context, message, success: true);
  }

  void failed(String Function(AppL10n l10n) action, Failure failure) {
    if (!_navigator.mounted) return;
    final context = _navigator.context;
    final l10n = context.l10n;
    showAppSnackBar(
      context,
      l10n.actionNotDone(action(l10n), failure.localized(l10n)),
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      Icons.check_circle,
      size: 22,
      color: Theme.of(context).colorScheme.tertiary,
    );
    if (AppMotion.disabled(context)) return icon;

    // Старт с паузой: сначала плашка, потом галочка.
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.standard + AppMotion.emphasized,
      curve: Interval(
        AppMotion.standard.inMilliseconds /
            (AppMotion.standard + AppMotion.emphasized).inMilliseconds,
        1,
        curve: Curves.easeOutBack,
      ),
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: icon,
    );
  }
}

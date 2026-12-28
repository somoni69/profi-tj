import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../a11y/large_text.dart';
import '../l10n/l10n.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

/// Верхняя панель: матовое стекло на всю ширину, заголовок под статус-баром.
class LiquidGlassAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LiquidGlassAppBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.automaticallyImplyLeading = true,
  });

  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool automaticallyImplyLeading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final top = MediaQuery.paddingOf(context).top;
    final reduced = LiquidGlassQuality.reducedOf(context);
    final leadingWidget =
        leading ??
        (automaticallyImplyLeading &&
                (ModalRoute.of(context)?.impliesAppBarDismissal ?? false)
            ? IconButton(
                tooltip: context.l10n.back,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.maybePop(context),
              )
            : null);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: scheme.brightness == Brightness.light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: SizedBox(
        height: preferredSize.height + top,
        child: LiquidGlassSurface(
          // На слабых GPU AppBar не blur-ит скролл под собой — только заливка.
          // Как панель вкладок, она сплошная: сквозь прежнюю, полупрозрачную,
          // строки списка читались под заголовком.
          sigma: reduced ? 0 : LiquidGlassTokens.blurLg,
          tint: reduced ? LiquidGlassTokens.fill(scheme, solid: true) : null,
          borderRadius: BorderRadius.zero,
          showShadow: false,
          specular: false,
          child: Container(
            padding: EdgeInsets.only(top: top),
            // Белая карточка под белой шапкой сливалась с ней.
            foregroundDecoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
            ),
            child: NavigationToolbar(
              // Слот 56, как у штатного AppBar: стрелка стоит по краю
              // содержимого (16), а нажатие — круг, а не вытянутый овал.
              leading: leadingWidget == null
                  ? null
                  : SizedBox(
                      width: kToolbarHeight,
                      child: Center(child: leadingWidget),
                    ),
              middleSpacing: leadingWidget == null ? 16 : 8,
              middle: IconTheme(
                data: IconThemeData(color: scheme.onSurface),
                child: DefaultTextStyle(
                  style: Theme.of(context).textTheme.titleLarge!.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                  // Имя собеседника крупным шрифтом уходило второй строкой под
                  // край шапки.
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  // Как у штатного AppBar: TalkBack называет экран при открытии,
                  // а крупный шрифт растёт до предела высоты шапки.
                  child: Semantics(
                    header: true,
                    namesRoute: defaultTargetPlatform == TargetPlatform.iOS
                        ? null
                        : true,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.34,
                      child: switch (title) {
                        Text(data: final data?, style: null) =>
                          WholeWordsText(data, singleLine: true),
                        _ => title,
                      },
                    ),
                  ),
                ),
              ),
              trailing: actions == null
                  ? null
                  : Row(mainAxisSize: MainAxisSize.min, children: actions!),
              centerMiddle: false,
            ),
          ),
        ),
      ),
    );
  }
}

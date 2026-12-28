import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final leadingWidget =
        leading ??
        (automaticallyImplyLeading &&
                (ModalRoute.of(context)?.impliesAppBarDismissal ?? false)
            ? IconButton(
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
          sigma: LiquidGlassQuality.reducedOf(context)
              ? 0
              : LiquidGlassTokens.blurLg,
          borderRadius: BorderRadius.zero,
          showShadow: false,
          specular: false,
          child: Padding(
            padding: EdgeInsets.only(top: top),
            child: NavigationToolbar(
              leading: leadingWidget,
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
                  child: title,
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

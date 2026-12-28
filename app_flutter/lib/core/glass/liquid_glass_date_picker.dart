import 'package:flutter/material.dart';

import '../a11y/large_text.dart';
import '../l10n/l10n.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

/// Выбор даты в стеклянном шите: календарь Material + подтверждение.
class GlassDatePicker {
  const GlassDatePicker._();

  static Future<DateTime?> show({
    required BuildContext context,
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    final l10n = context.l10n;
    var selected = initialDate;
    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      // Шторка вкладки открывалась под нижней панелью: последние строки было
      // не нажать.
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        final stacked = sheetContext.largeText;
        Widget slot(Widget button) => stacked
            ? SizedBox(width: double.infinity, child: button)
            : Expanded(child: button);
        return SizedBox(
          width: MediaQuery.sizeOf(sheetContext).width,
          child: LiquidGlassSurface(
            sigma: LiquidGlassTokens.sigma(sheetContext, LiquidGlassTokens.blurXl),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            showShadow: false,
            padding: EdgeInsets.only(
              top: 10,
              bottom: 16 + MediaQuery.paddingOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.pickDate,
                      style: Theme.of(sheetContext).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                // Крупный шрифт на невысоком экране: календарь прокручивается,
                // а кнопки остаются на виду. Раньше они уходили за край.
                Flexible(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Material(
                      type: MaterialType.transparency,
                      // Клетки календаря не растут: «28» рвалось на две строки.
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.2,
                        // Во всю ширину шторки: клетка дня — 48, под палец.
                        child: CalendarDatePicker(
                          initialDate: initialDate,
                          firstDate: firstDate,
                          lastDate: lastDate,
                          onDateChanged: (date) => selected = date,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Flex(
                    direction: stacked ? Axis.vertical : Axis.horizontal,
                    mainAxisSize: MainAxisSize.min,
                    verticalDirection: VerticalDirection.up,
                    children: [
                      slot(
                        TextButton(
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: Text(l10n.cancel),
                        ),
                      ),
                      const SizedBox(width: 8, height: 8),
                      slot(
                        FilledButton(
                          key: const Key('date_picker_confirm'),
                          onPressed: () =>
                              Navigator.of(sheetContext).pop(selected),
                          child: Text(l10n.confirm),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

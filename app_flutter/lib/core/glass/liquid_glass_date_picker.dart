import 'package:flutter/material.dart';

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
        return SizedBox(
          width: MediaQuery.sizeOf(sheetContext).width,
          child: LiquidGlassSurface(
            sigma: LiquidGlassTokens.sigma(sheetContext, LiquidGlassTokens.blurXl),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            showShadow: false,
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              16 + MediaQuery.paddingOf(sheetContext).bottom,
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
                Text(
                  l10n.pickDate,
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Material(
                  type: MaterialType.transparency,
                  child: CalendarDatePicker(
                    initialDate: initialDate,
                    firstDate: firstDate,
                    lastDate: lastDate,
                    onDateChanged: (date) => selected = date,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: Text(l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        key: const Key('date_picker_confirm'),
                        onPressed: () =>
                            Navigator.of(sheetContext).pop(selected),
                        child: Text(l10n.confirm),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

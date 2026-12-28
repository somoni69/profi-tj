import 'package:flutter/material.dart';

import '../a11y/large_text.dart';
import 'liquid_glass_sheet.dart';
import 'liquid_glass_surface.dart';
import 'liquid_glass_tokens.dart';

/// Опция стеклянного пикера. [value] может быть null («Все»).
class GlassOption<T> {
  const GlassOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Выбор опции в стеклянном шите. Возвращает выбранную опцию (обёртку),
/// чтобы null-значение отличалось от закрытия шита.
class GlassOptionPicker {
  const GlassOptionPicker._();

  static Future<GlassOption<T>?> show<T>({
    required BuildContext context,
    required String title,
    required List<GlassOption<T>> options,
    T? selected,
  }) {
    return showGlassSheet<GlassOption<T>>(
      context: context,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        return LiquidGlassSurface(
          sigma: LiquidGlassTokens.sigma(sheetContext, LiquidGlassTokens.blurXl),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          showShadow: false,
          // 8 здесь и 8 внутри строк: заголовок и варианты в одну линию, 16.
          padding: EdgeInsets.fromLTRB(
            8,
            10,
            8,
            16 + MediaQuery.paddingOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: scheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Material(
                  type: MaterialType.transparency,
                  child: ListView.builder(
                    shrinkWrap: true,
                    // Низ экрана уже учла шторка: список добавлял его ещё раз.
                    padding: EdgeInsets.zero,
                    itemCount: options.length,
                    itemBuilder: (context, index) {
                      final option = options[index];
                      final isSelected = option.value == selected;
                      return ListTile(
                        key: Key('glass_option_$index'),
                        // Для TalkBack: галочку справа он не читает.
                        selected: isSelected,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          option.label,
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(Icons.check, color: scheme.primary)
                            : null,
                        onTap: () => Navigator.of(sheetContext).pop(option),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Поле-триггер в стиле остальных полей формы: тап открывает стеклянный пикер.
class GlassPickerField<T> extends StatelessWidget {
  const GlassPickerField({
    super.key,
    required this.label,
    required this.options,
    this.value,
    this.onChanged,
    this.enabled = true,
  });

  final String label;
  final List<GlassOption<T>> options;
  final T? value;
  final ValueChanged<T?>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selectedOption = options.where((o) => o.value == value).firstOrNull;
    final displayText = selectedOption?.label ?? '';

    Future<void> open() async {
      final picked = await GlassOptionPicker.show<T>(
        context: context,
        title: label,
        options: options,
        selected: value,
      );
      if (picked != null) onChanged?.call(picked.value);
    }

    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      value: displayText,
      onTap: enabled ? open : null,
      // Подпись и значение внутри поля те же: TalkBack читал их дважды.
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? open : null,
        child: InputDecorator(
          decoration: InputDecoration(labelText: label, enabled: enabled),
          isEmpty: displayText.isEmpty,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  displayText,
                  maxLines: context.largeText ? 3 : 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: enabled
                        ? scheme.onSurface
                        : scheme.onSurface.withValues(alpha: 0.38),
                  ),
                ),
              ),
              Icon(Icons.arrow_drop_down, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

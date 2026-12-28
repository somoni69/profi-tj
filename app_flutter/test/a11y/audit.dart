import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/glass/liquid_glass.dart';
import 'package:profi_tj/core/theme/app_theme.dart';
import 'package:profi_tj/features/orders/presentation/widgets/order_card.dart';

/// Проверка одного кадра: нажатия, подписи, контраст, крупный шрифт.
///
/// Нарушения копятся, а не роняют тест на первом: видно весь экран сразу.
class A11yAudit {
  A11yAudit(this.mode, {required this.closeLabel});

  final String closeLabel;

  /// Подпись режима в сообщении: «светлая, ru, ×1.0».
  final String mode;

  /// вид → сообщения без повторов.
  final Map<String, Set<String>> problems = {};

  void _add(String kind, String message) =>
      problems.putIfAbsent(kind, () => {}).add(message);

  String report() => [
    for (final entry in problems.entries) ...[
      '— ${entry.key}: ${entry.value.length}',
      for (final message in entry.value) '   [$mode] $message',
    ],
  ].join('\n');

  /// Нажатия, подписи, роли, обрезка и перекрытие.
  Future<void> checkLayout(WidgetTester tester, String screen) async {
    final error = tester.takeException();
    if (error != null) {
      _add('ошибка раскладки', '$screen: ${'$error'.split('\n').first}');
    }
    _semantics(tester, screen);
    _text(tester, screen);
    _reachable(tester, screen);
    // На 320 dp пять звёзд и четыре вкладки по 48 не помещаются: там 44.
    final narrow = _size(tester).width < 360;
    await _guideline(
      tester,
      screen,
      'нажатие меньше ${narrow ? 44 : 48}',
      narrow ? iOSTapTargetGuideline : androidTapTargetGuideline,
    );
    await _guideline(
      tester,
      screen,
      'кнопка без подписи',
      labeledTapTargetGuideline,
    );
  }

  /// Контраст: правило Flutter и точный замер по цвету стиля — он видит и
  /// значки, и серые кнопки, и подписи внутри карточек.
  Future<void> checkContrast(WidgetTester tester, String screen) async {
    // Шрифт здесь тестовый, широкий: раскладку проверяет checkLayout.
    while (tester.takeException() != null) {}
    await _guideline(tester, screen, 'контраст (Flutter)', textContrastGuideline);
    await _contrast(tester, screen);
  }

  Future<void> _guideline(
    WidgetTester tester,
    String screen,
    String kind,
    AccessibilityGuideline guideline,
  ) async {
    final result = await guideline.evaluate(tester);
    if (result.passed) return;
    for (final part in (result.reason ?? '').split('See also')) {
      final text = part.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.toLowerCase().contains('expected')) {
        _add(kind, '$screen: ${_short(text)}');
      }
    }
  }

  static String _short(String text) {
    final label = RegExp('label: "(.*?)"').firstMatch(text)?.group(1) ??
        RegExp(r'Rect\.fromLTRB\(.*?\)').firstMatch(text)?.group(0);
    final size = RegExp(r'expected tap target.*|Expected contrast.*').firstMatch(text)?.group(0);
    return '${label ?? ''} ${size ?? 'без подписи'}'.trim();
  }

  // ── Скринридер ───────────────────────────────────────────────────────────

  /// Остановки TalkBack по порядку. Служебные узлы Flutter, на которые фокус
  /// не встаёт, пропускаем.
  static List<SemanticsNode> _stops(WidgetTester tester) => [
    for (final node in tester.semantics.simulatedAccessibilityTraversal())
      if (!node.flagsCollection.isAccessibilityFocusBlocked)
        node,
  ];

  static String describe(SemanticsNode node) {
    final d = node.getSemanticsData();
    final f = d.flagsCollection;
    return [
      if (f.isHeader) 'заголовок',
      if (f.isButton) 'кнопка',
      if (f.isTextField) 'поле',
      if (f.isImage) 'картинка',
      if (f.isLink) 'ссылка',
      if (f.isSelected == ui.Tristate.isTrue) 'выбрано',
      if (f.isEnabled == ui.Tristate.isFalse) 'выкл',
      if (f.isToggled != ui.Tristate.none) 'переключатель',
      if (f.isExpanded == ui.Tristate.isTrue) 'раскрыто',
      if (f.isExpanded == ui.Tristate.isFalse) 'свёрнуто',
      if (f.isLiveRegion) 'объявляется',
      '«${d.label.replaceAll('\n', ' ⏎ ')}»',
      if (d.value.isNotEmpty) '= «${d.value.replaceAll('\n', ' ⏎ ')}»',
      if (d.hint.isNotEmpty) 'hint «${d.hint}»',
      if (d.tooltip.isNotEmpty) 'tip «${d.tooltip}»',
      if (d.hasAction(SemanticsAction.tap)) '[tap]',
    ].join(' ');
  }

  static List<String> dump(WidgetTester tester) => [
    for (final node in _stops(tester)) describe(node),
  ];

  void _semantics(WidgetTester tester, String screen) {
    for (final node in _stops(tester)) {
      final d = node.getSemanticsData();
      final f = d.flagsCollection;
      final label = d.label.trim();
      final role =
          f.isButton ||
          f.isTextField ||
          f.isLink ||
          f.isSlider ||
          f.isToggled != ui.Tristate.none ||
          f.isChecked != ui.CheckedState.none ||
          f.isExpanded != ui.Tristate.none;
      // Область вокруг шторки и диалога: «Закрыть» — и есть её роль.
      final barrier = label == closeLabel;
      if (d.hasAction(SemanticsAction.tap) &&
          !role &&
          !barrier &&
          label.isNotEmpty) {
        _add('нажатие без роли', '$screen: ${describe(node)}');
      }
      if (f.isButton && label.isEmpty && d.tooltip.isEmpty) {
        _add('кнопка без подписи', '$screen: ${describe(node)}');
      }
      final parts = [
        for (final part in label.split('\n'))
          if (part.trim().isNotEmpty) part.trim(),
        if (d.tooltip.isNotEmpty) d.tooltip,
        if (d.value.isNotEmpty) d.value,
      ];
      for (var i = 1; i < parts.length; i++) {
        if (parts[i] == parts[i - 1]) {
          _add('подпись дважды', '$screen: ${describe(node)}');
        }
      }
      if (f.isImage && label.isEmpty && d.hasAction(SemanticsAction.tap)) {
        _add('картинка без описания', '$screen: ${describe(node)}');
      }
    }
  }

  // ── Текст ────────────────────────────────────────────────────────────────

  static Iterable<RenderParagraph> _paragraphs(WidgetTester tester) sync* {
    final screen = Offset.zero & _size(tester);
    for (final element in find.byType(RichText).evaluate()) {
      final box = element.renderObject;
      if (box is! RenderParagraph || !box.hasSize || box.size.isEmpty) continue;
      final text = box.text.toPlainText();
      if (text.trim().isEmpty) continue;
      if (!screen.overlaps(rectOf(box))) continue;
      if (!_painted(element) || _occluded(tester, element, box)) continue;
      yield box;
    }
  }

  static bool _painted(Element element) {
    var visible = true;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is Offstage && widget.offstage ||
          widget is Opacity && widget.opacity == 0 ||
          widget is FadeTransition && widget.opacity.value == 0) {
        visible = false;
      }
      return visible;
    });
    return visible && _onTop(element);
  }

  /// Список уехал под шапку или нижнюю панель: этого текста не видно.
  static bool _occluded(WidgetTester tester, Element element, RenderBox box) {
    final center = rectOf(box).center;
    if (!(Offset.zero & _size(tester)).contains(center)) return true;
    final own = _panel(element);
    if (own != null) return false;
    for (final panel in [
      find.byType(LiquidGlassAppBar),
      find.byType(LiquidGlassSplitBottomBar),
      find.byType(SnackBar),
    ]) {
      for (final other in panel.hitTestable().evaluate()) {
        if (rectOf(other.renderObject! as RenderBox).overlaps(rectOf(box))) {
          return true;
        }
      }
    }
    return false;
  }

  static Widget? _panel(Element element) {
    Widget? panel;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is LiquidGlassAppBar ||
          widget is LiquidGlassSplitBottomBar ||
          widget is SnackBar) {
        panel = widget;
      }
      return panel == null;
    });
    return panel;
  }

  /// Экран под открытым диалогом или новым экраном не проверяем: у вкладок
  /// свой навигатор, поэтому смотрим всю цепочку.
  static bool _onTop(Element element) {
    BuildContext context = element;
    while (true) {
      final route = ModalRoute.of(context);
      if (route == null) return true;
      if (!route.isCurrent) return false;
      context = route.navigator!.context;
    }
  }

  static Size _size(WidgetTester tester) =>
      tester.view.physicalSize / tester.view.devicePixelRatio;

  static Rect rectOf(RenderBox box) => MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );

  static bool _isIcon(RenderParagraph paragraph) =>
      paragraph.text.style?.fontFamily == 'MaterialIcons';

  static double _scaleOf(RenderBox box) {
    final m = box.getTransformTo(null);
    return math.sqrt(m.entry(0, 0) * m.entry(0, 0) + m.entry(1, 0) * m.entry(1, 0));
  }

  /// Короткий анонс, полный текст которого — на следующем экране: описание
  /// заказа в ленте, последнее сообщение чата, список услуг ниши.
  static bool _preview(RenderParagraph paragraph) {
    final creator = paragraph.debugCreator;
    if (creator is! DebugCreator) return false;
    var preview = false;
    creator.element.visitAncestorElements((ancestor) {
      final key = ancestor.widget.key;
      final name = key is ValueKey<String> ? key.value : '';
      preview =
          ancestor.widget is OrderCardWidget && paragraph.maxLines == 2 ||
          name.startsWith('chat_thread_') ||
          name.startsWith('category_') ||
          // Место в строке ввода занимают две кнопки по 56.
          name == 'chat_input_field' ||
          // Ширина пилюли вкладки постоянна, вид панели утверждён.
          name == 'bottom_nav';
      return !preview;
    });
    return preview;
  }

  static bool _inFittedBox(RenderObject object) {
    for (var node = object.parent; node != null; node = node.parent) {
      if (node is RenderFittedBox) return true;
    }
    return false;
  }

  static double _fontSize(RenderParagraph paragraph) {
    double? size;
    paragraph.text.visitChildren((span) {
      if (span is TextSpan && (span.text ?? '').isNotEmpty) {
        size ??= span.style?.fontSize;
      }
      return size == null;
    });
    return size ?? paragraph.text.style?.fontSize ?? 14;
  }

  void _text(WidgetTester tester, String screen) {
    for (final paragraph in _paragraphs(tester)) {
      if (_isIcon(paragraph)) continue;
      final text = paragraph.text.toPlainText();
      final faded =
          !paragraph.softWrap &&
          paragraph.getMaxIntrinsicWidth(double.infinity) >
              paragraph.size.width + 1;
      // Подпись в две строки, а места на одну: вторая срезана.
      final clipped =
          paragraph.softWrap &&
          !paragraph.didExceedMaxLines &&
          paragraph.getMaxIntrinsicHeight(paragraph.size.width) >
              paragraph.size.height + 2;
      if (paragraph.didExceedMaxLines || faded || clipped) {
        if (!_preview(paragraph)) _add('текст обрезан', '$screen: «$text»');
      } else if (paragraph.softWrap &&
          paragraph.getMinIntrinsicWidth(double.infinity) >
              paragraph.size.width + 1) {
        _add('слово разорвано', '$screen: «$text»');
      }
      final base = _fontSize(paragraph);
      final shown = paragraph.textScaler.scale(base) * _scaleOf(paragraph);
      if (shown < base * 0.9 &&
          _inFittedBox(paragraph) &&
          !_preview(paragraph)) {
        _add(
          'текст ужат',
          '$screen: «$text» ${base.toStringAsFixed(1)} → '
              '${shown.toStringAsFixed(1)}',
        );
      }
    }
  }

  /// Кнопка на экране, но поверх неё что-то лежит.
  void _reachable(WidgetTester tester, String screen) {
    final size = _size(tester);
    final buttons = find.byWidgetPredicate(
      (w) => w is ButtonStyleButton && w.enabled || w is IconButton && w.onPressed != null,
    );
    final hittable = buttons.hitTestable().evaluate().toSet();
    for (final element in buttons.evaluate()) {
      final box = element.renderObject;
      if (box is! RenderBox || !box.hasSize || !_painted(element)) continue;
      final center = rectOf(box).center;
      if (!(Offset.zero & size).contains(center)) continue;
      if (hittable.contains(element)) continue;
      // Снекбар уходит сам через четыре секунды.
      if (_underSnackBar(center)) continue;
      // Уехавшая под шапку или панель прокруткой — достаётся прокруткой.
      if (_canScrollTo(element)) continue;
      _add('кнопка перекрыта', '$screen: ${element.widget.key ?? element.widget.runtimeType} $center');
    }
  }

  static bool _underSnackBar(Offset point) => find
      .byType(SnackBar)
      .hitTestable()
      .evaluate()
      .any((e) => rectOf(e.renderObject! as RenderBox).contains(point));

  static bool _canScrollTo(Element element) {
    final position = Scrollable.maybeOf(element)?.position;
    if (position == null) return false;
    return position.pixels < position.maxScrollExtent - 1 ||
        position.maxScrollExtent > 0 && position.pixels > 1 &&
            rectOf(element.renderObject! as RenderBox).center.dy < 200;
  }

  // ── Контраст ─────────────────────────────────────────────────────────────

  static double ratio(Color a, Color b) {
    final la = a.computeLuminance() + 0.05;
    final lb = b.computeLuminance() + 0.05;
    return la > lb ? la / lb : lb / la;
  }

  Future<void> _contrast(WidgetTester tester, String screen) async {
    final view = tester.binding.renderViews.first;
    final layer = view.debugLayer! as OffsetLayer;
    late final int width;
    late final ByteData pixels;
    await tester.runAsync(() async {
      final image = await layer.toImage(
        view.paintBounds,
        pixelRatio: 1 / tester.view.devicePixelRatio,
      );
      width = image.width;
      pixels = (await image.toByteData())!;
      image.dispose();
    });
    final height = pixels.lengthInBytes ~/ 4 ~/ width;
    final screenRect = Offset.zero & Size(width.toDouble(), height.toDouble());

    for (final paragraph in _paragraphs(tester)) {
      final style = _styleOf(paragraph);
      final color = style?.color;
      if (color == null || color.a == 0) continue;
      if (_allowed(paragraph, color)) continue;
      final rect = rectOf(paragraph).intersect(screenRect);
      if (rect.width < 2 || rect.height < 2) continue;
      // Фон — самый частый цвет вокруг знаков, не считая цвета самих знаков.
      final counts = <int, int>{};
      final area = rect.inflate(2).intersect(screenRect);
      for (var y = area.top.floor(); y < area.bottom.floor(); y++) {
        for (var x = area.left.floor(); x < area.right.floor(); x++) {
          final rgba = pixels.getUint32((y * width + x) * 4);
          counts[rgba] = (counts[rgba] ?? 0) + 1;
        }
      }
      if (counts.isEmpty) continue;
      Color unpack(int v) => Color.fromARGB(255, v >> 24 & 255, v >> 16 & 255, v >> 8 & 255);
      final ranked = counts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final opaque = color.withValues(alpha: 1);
      final background = ranked
          .map((e) => unpack(e.key))
          .firstWhere((c) => ratio(c, opaque) > 1.03, orElse: () => opaque);
      final shown = Color.alphaBlend(color, background);
      final icon = _isIcon(paragraph);
      final size = _fontSize(paragraph);
      final large =
          size >= 18.66 ||
          size >= 14 * 4 / 3 && (style?.fontWeight?.value ?? 400) >= 700;
      final need = icon || large ? 3.0 : 4.5;
      final got = ratio(shown, background);
      if (got < need - 0.01) {
        final what = icon
            ? 'значок ${paragraph.text.toPlainText().codeUnits.map((c) => c.toRadixString(16)).join()}'
            : '«${paragraph.text.toPlainText()}»';
        _add(
          _disabled(paragraph)
              ? 'контраст неактивного'
              : icon
              ? 'контраст значка'
              : 'контраст текста',
          '$screen: $what ${got.toStringAsFixed(2)} < $need '
              '(${_hex(shown)} на ${_hex(background)})',
        );
      }
    }
  }

  /// Осознанные исключения.
  static bool _allowed(RenderParagraph paragraph, Color color) {
    // Янтарь и зелёный бренда на светлом — 2.2 и 2.8. Это значки рядом с тем же
    // словом или числом; менять цвета бренда решает владелец.
    if (_isIcon(paragraph) &&
        (color == AppColors.accent || color == AppColors.success)) {
      return true;
    }
    // Прошедшие дни календаря: недоступны и должны так выглядеть.
    final creator = paragraph.debugCreator;
    return color.a < 1 &&
        creator is DebugCreator &&
        creator.element.findAncestorWidgetOfExactType<CalendarDatePicker>() !=
            null;
  }

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  static TextStyle? _styleOf(RenderParagraph paragraph) {
    TextStyle? style = paragraph.text.style;
    paragraph.text.visitChildren((span) {
      if (span is TextSpan && (span.text ?? '').isNotEmpty) {
        style = (paragraph.text.style ?? const TextStyle()).merge(span.style);
        return false;
      }
      return true;
    });
    return style;
  }

  static bool _disabled(RenderParagraph paragraph) {
    final creator = paragraph.debugCreator;
    if (creator is! DebugCreator) return false;
    var disabled = false;
    creator.element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is ButtonStyleButton) {
        disabled = !widget.enabled;
        return false;
      }
      return true;
    });
    return disabled;
  }
}

/// Настоящие шрифты приложения: с тестовым шрифтом ширина слов другая.
Future<void> loadAppFonts() async {
  for (final (family, asset) in [
    ('Onest', 'assets/fonts/Onest-Variable.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

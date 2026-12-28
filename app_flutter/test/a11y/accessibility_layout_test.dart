import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audit.dart';
import 'walk.dart';

/// Все экраны, шторки и диалоги обычным и крупным шрифтом: размер нажатия,
/// подписи и роли для TalkBack, обрезанный и ужатый текст, перекрытые кнопки.
///
/// Экран добавляется одной строкой `look` в `walk.dart`.
void main() {
  setUpAll(loadAppFonts);

  const phone = Size(360, 740);
  const narrow = Size(320, 640);
  const light = Brightness.light;

  const modes = <WalkMode>[
    (size: phone, scale: 1, theme: light, locale: 'ru'),
    (size: phone, scale: 1, theme: light, locale: 'tg'),
    (size: narrow, scale: 1.3, theme: light, locale: 'ru'),
    (size: narrow, scale: 1.5, theme: light, locale: 'tg'),
    (size: phone, scale: 2, theme: light, locale: 'ru'),
    (size: narrow, scale: 2, theme: light, locale: 'tg'),
  ];

  for (final mode in modes) {
    final name = '${mode.locale}, ×${mode.scale}, ${mode.size.width.round()} dp';
    for (final visitor in Visitor.values) {
      testWidgets('$name: ${visitor.label}', (tester) async {
        final semantics = tester.ensureSemantics();
        final audit = A11yAudit(name, closeLabel: mode.l10n.close);
        await Walk(
          tester,
          mode,
          (screen) => audit.checkLayout(tester, screen),
        ).run(visitor);
        semantics.dispose();
        expect(audit.problems, isEmpty, reason: audit.report());
      });
    }
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'audit.dart';
import 'walk.dart';

/// Контраст текста, значков и неактивных кнопок в обеих темах.
///
/// Шрифты приложения здесь нарочно не загружены: знаки тестового шрифта —
/// сплошные квадраты. На настоящем мелком шрифте правило Flutter принимает
/// сглаженные края букв за их цвет и ругается на чёрный по белому. Экран
/// просторный, чтобы широкие квадраты поместились: на контраст размер не влияет.
void main() {
  for (final theme in Brightness.values) {
    for (final visitor in Visitor.values) {
      testWidgets('${theme.name}: ${visitor.label}', (tester) async {
        final semantics = tester.ensureSemantics();
        final WalkMode mode = (
          size: const Size(900, 1500),
          scale: 1,
          theme: theme,
          locale: 'ru',
        );
        final audit = A11yAudit(theme.name, closeLabel: mode.l10n.close);
        await Walk(
          tester,
          mode,
          (screen) => audit.checkContrast(tester, screen),
        ).run(visitor);
        semantics.dispose();
        expect(audit.problems, isEmpty, reason: audit.report());
      });
    }
  }
}

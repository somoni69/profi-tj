import 'package:flutter/material.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';

import '../../test/a11y/audit.dart';
import '../../test/a11y/walk.dart';
import 'camera.dart';
import 'photos.dart';
import 'tour.dart';

/// Снимки экранов приложения без телефона. Что где лежит — в README.md рядом.
void main() {
  const phone = Size(360, 780);
  const narrow = Size(320, 640);
  final albums = [
    Album('ru_light_360', 'русский, светлая, 360×780', (
      size: phone,
      scale: 1,
      theme: Brightness.light,
      locale: 'ru',
    ), full: true),
    Album('tg_large_320', 'таджикский, крупный шрифт ×1.3, 320×640', (
      size: narrow,
      scale: 1.3,
      theme: Brightness.light,
      locale: 'tg',
    )),
    Album('ru_dark_360', 'русский, тёмная, 360×780', (
      size: phone,
      scale: 1,
      theme: Brightness.dark,
      locale: 'ru',
    )),
  ];
  late ImagePickerService picker;

  setUpAll(() async {
    // Снимки прошлого запуска смешались бы с новыми.
    if (outputDir.existsSync()) outputDir.deleteSync(recursive: true);
    await loadAppFonts();
    picker = await installPhotos();
  });

  for (final album in albums) {
    for (final visitor in Visitor.values) {
      testWidgets('${album.name}: ${visitor.label}', (tester) async {
        // Недогруженная картинка прошлого теста уже никогда не загрузится.
        imageCache
          ..clear()
          ..clearLiveImages();
        rootBundle.clear();

        final camera = Camera(tester, album, visitor);
        final tour = Tour(tester, album.mode, camera, picker);
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          // Сбой самого теста должен дойти до него, остальное — в список.
          if (details.library == 'Flutter test framework') {
            previous?.call(details);
          } else {
            camera.onError(details);
          }
        };
        debugDisableShadows = false;
        try {
          try {
            await tour.run(visitor);
          } on Object catch (error) {
            await camera.failed('обход прерван', error);
            await tour.finish();
          }
          await camera.finish();
        } finally {
          debugDisableShadows = true;
          FlutterError.onError = previous;
          writeIndex(albums);
        }
        // Снимки уже на диске. Красный тест говорит, что показано не всё.
        expect(camera.failures, isEmpty, reason: camera.failures.join('\n'));
      });
    }

    test('${album.name}: общий лист', () async {
      await writeSheet(
        [
          for (final shot in album.shots)
            if (shot.onSheet) shot,
        ],
        '${album.dir.path}/sheet.png',
        album.title,
        cell: 200,
      );
      writeIndex(albums);
    });
  }
}

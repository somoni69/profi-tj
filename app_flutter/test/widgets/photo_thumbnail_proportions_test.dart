import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:profi_tj/core/di/injection.dart';
import 'package:profi_tj/core/utils/image_picker_service.dart';

import '../support/server/app_driver.dart';
import '../support/server/fake_server.dart';

/// Миниатюра снимка сохраняет его пропорции и не разворачивает в память
/// мегапиксели с камеры.
Future<String> _photo(WidgetTester tester, int width, int height) async {
  final dir = Directory.systemTemp.createTempSync('profi_shape');
  addTearDown(() => dir.deleteSync(recursive: true));
  final file = File('${dir.path}/photo.png');
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(Colors.red, BlendMode.src);
    final image = await recorder.endRecording().toImage(width, height);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
  });
  return file.path;
}

Future<ui.Image> _decoded(WidgetTester tester, AppDriver app) async {
  final raw = find.byWidgetPredicate(
    (widget) => widget is RawImage && widget.image != null,
  );
  for (var i = 0; i < 20 && raw.evaluate().isEmpty; i++) {
    await app.settleIo();
  }
  return tester.widget<RawImage>(raw.first).image!;
}

void main() {
  for (final (name, width, height) in [
    ('лёжа', 1600, 1200),
    ('стоя', 1200, 1600),
  ]) {
    testWidgets('черновик: снимок $name', (tester) async {
      await setupServerDependencies(
        FakeServer(),
        prefs: {'onboarding_done': true, 'order_draft': '{"step":1}'},
      );
      mockPathProvider();
      final path = await _photo(tester, width, height);
      getIt
        ..unregister<ImagePickerService>()
        ..registerSingleton<ImagePickerService>(FakePicker(path));
      final app = await AppDriver.start(tester);
      await app.open('/order/create');
      await app.tap('add_photo_button');

      final image = await _decoded(tester, app);
      expect(image.width / image.height, closeTo(width / height, 0.02));
      expect(image.width * image.height, lessThan(220 * 220));
      // Резкости хватает: короткая сторона не меньше места на экране.
      expect(
        image.width < image.height ? image.width : image.height,
        greaterThanOrEqualTo(88),
      );
    });
  }
}

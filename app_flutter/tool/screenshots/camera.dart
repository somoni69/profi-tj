import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/a11y/walk.dart';

final Directory outputDir = Directory('build/screenshots');

/// Один снимок: файл, уменьшенная копия для листа и что сломалось на экране.
class Shot {
  Shot({
    required this.visitor,
    required this.screen,
    required this.file,
    required this.thumb,
    required this.notes,
    required this.doubt,
    required this.onSheet,
  });

  final Visitor visitor;
  final String screen;
  final String file;
  final ui.Image thumb;

  /// Ошибки раскладки, замеченные до этого снимка.
  final List<String> notes;

  /// Шаг, который не удался перед снимком: экран может быть не тем, что в подписи.
  final String? doubt;

  /// Промежуточные кадры прокрутки лежат файлами, на лист не идут.
  bool onSheet;
}

/// Снимки одного режима: размер, шрифт, тема и язык.
class Album {
  Album(this.name, this.title, this.mode, {this.full = false});

  final String name;
  final String title;
  final WalkMode mode;

  /// Все кадры обхода. Иначе — только целые экраны: верх и низ.
  final bool full;

  final List<Shot> shots = [];
  final List<String> failures = [];
  final List<String> layoutErrors = [];

  Directory get dir => Directory('${outputDir.path}/$name');
}

/// Снимает экраны обхода и записывает всё, что при этом сломалось.
class Camera {
  Camera(this.tester, this.album, this.visitor);

  final WidgetTester tester;
  final Album album;
  final Visitor visitor;

  /// Сбои этого посетителя. Обход они не останавливают.
  final List<String> failures = [];

  /// Текущий экран снимается целиком, а не как промежуточное состояние.
  bool whole = true;

  final Set<String> _errors = {};
  final List<String> _notes = [];
  String? _doubt;
  String? _scrolled;

  void onError(FlutterErrorDetails details) {
    final message = details.exceptionAsString().trim().split('\n').first;
    // «Row:file:///…/lib/features/x.dart:12:3» — виджет, который не поместился.
    final place = RegExp(
      r'(\w+):file://\S*?/(lib/\S+?:\d+)',
    ).firstMatch(details.toString());
    _errors.add(
      place == null ? message : '$message (${place[1]}, ${place[2]})',
    );
  }

  Future<void> failed(String step, Object error) async {
    final reason = '$error'.trim().split('\n').first;
    failures.add('$step: $reason');
    album.failures.add('${visitor.label}, $step: $reason');
    _doubt = step;
    await shoot('сбой, $step');
  }

  /// Открыт экран по адресу: прошлый сбой на нём уже не сказывается.
  void trust() => _doubt = null;

  Future<void> onScreen(String screen) async {
    _collect(screen);
    final scrolled = screen.contains('↓');
    if (album.full) {
      await shoot(screen, onSheet: !scrolled);
    } else if (scrolled) {
      _scrolled = screen;
    } else if (whole) {
      await shoot(screen);
    }
  }

  /// Экран прокручен до конца: на листе нужен и низ.
  Future<void> endOfScreen() async {
    final scrolled = _scrolled;
    _scrolled = null;
    if (scrolled != null) {
      await shoot(scrolled);
    } else if (album.full && album.shots.isNotEmpty) {
      album.shots.last.onSheet = true;
    }
  }

  void _collect(String screen) {
    for (final error in _errors) {
      _notes.add(error);
      album.layoutErrors.add('${visitor.label}, «$screen»: $error');
    }
    _errors.clear();
  }

  Future<void> shoot(String screen, {bool onSheet = true}) async {
    _collect(screen);
    try {
      await _loadImages();
    } on Object catch (error) {
      album.failures.add('${visitor.label}, картинки «$screen»: $error');
    }
    // Ошибка внутри runAsync уронила бы тест, поэтому ловим её там же.
    await tester.runAsync(() async {
      try {
        final view = tester.binding.renderViews.first;
        final layer = view.debugLayer! as OffsetLayer;
        final image = await layer.toImage(view.paintBounds);
        final number = '${album.shots.length + 1}'.padLeft(3, '0');
        final file = '${number}_${_slug(screen)}.png';
        await _save(image, '${album.dir.path}/$file');
        final thumb = await _resized(image, _thumbWidth);
        image.dispose();
        album.shots.add(
          Shot(
            visitor: visitor,
            screen: screen,
            file: file,
            thumb: thumb,
            notes: [..._notes],
            doubt: _doubt,
            onSheet: onSheet,
          ),
        );
        _notes.clear();
      } on Object catch (error) {
        failures.add('снимок «$screen»: $error');
        album.failures.add('${visitor.label}, снимок «$screen»: $error');
      }
    });
  }

  /// Декодирование идёт в настоящем времени, а кадры теста — в поддельном:
  /// чередуем их, пока картинки не готовы.
  Future<void> _loadImages() async {
    if (imageCache.pendingImageCount == 0) return;
    for (var i = 0; i < 12 && imageCache.pendingImageCount > 0; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    // Картинка проявляется поверх заглушки.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  /// Лист посетителя и список ошибок: пишем сразу, чтобы они остались, даже
  /// если следующие экраны не успеют.
  Future<void> finish() async {
    _collect('конец обхода');
    await tester.runAsync(() async {
      try {
        await writeSheet(
          [
            for (final shot in album.shots)
              if (shot.visitor == visitor && shot.onSheet) shot,
          ],
          '${album.dir.path}/sheet_${visitor.name}.png',
          '${album.title}: ${visitor.label}',
        );
      } on Object catch (error) {
        failures.add('лист: $error');
        album.failures.add('${visitor.label}, лист: $error');
      }
    });
  }
}

const int _thumbWidth = 280;

Future<void> _save(ui.Image image, String path) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

Rect _bounds(ui.Image image) =>
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());

Future<ui.Image> _resized(ui.Image source, int width) {
  final height = (source.height * width / source.width).round();
  return _draw(
    width,
    height,
    (canvas) => canvas.drawImageRect(
      source,
      _bounds(source),
      Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      Paint()..filterQuality = FilterQuality.medium,
    ),
  );
}

Future<ui.Image> _draw(
  int width,
  int height,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

/// Общий лист: по пять экранов в ряд, с подписями. Красная рамка — ошибка
/// раскладки, оранжевая — перед снимком не удался шаг обхода.
Future<void> writeSheet(
  List<Shot> shots,
  String path,
  String title, {
  double cell = 280,
}) async {
  if (shots.isEmpty) return;
  const perRow = 5;
  const gap = 20.0;
  const caption = 48.0;
  const header = 60.0;
  double heightOf(Shot shot) => cell * shot.thumb.height / shot.thumb.width;
  final tallest = shots
      .map(heightOf)
      .reduce((a, b) => a > b ? a : b);
  final rowHeight = caption + tallest + gap;
  final rows = (shots.length / perRow).ceil();
  final width = (gap + perRow * (cell + gap)).ceil();
  final height = (header + rows * rowHeight).ceil();

  void text(Canvas canvas, String value, Offset at, double size, Color color) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(fontFamily: 'Onest', fontSize: size, color: color),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: size > 20 ? width - gap * 2 : cell);
    painter
      ..paint(canvas, at)
      ..dispose();
  }

  final sheet = await _draw(width, height, (canvas) {
    canvas.drawColor(const Color(0xFFD5D8DC), BlendMode.src);
    text(canvas, title, const Offset(gap, 14), 24, const Color(0xFF17191D));
    for (final (index, shot) in shots.indexed) {
      final left = gap + index % perRow * (cell + gap);
      final top = header + index ~/ perRow * rowHeight;
      final color = shot.notes.isNotEmpty
          ? const Color(0xFFD00000)
          : shot.doubt != null
          ? const Color(0xFFB45309)
          : const Color(0xFF17191D);
      text(
        canvas,
        '${shot.file.substring(0, 3)} ${shot.screen}',
        Offset(left, top),
        15,
        color,
      );
      final frame = Rect.fromLTWH(left, top + caption, cell, heightOf(shot));
      canvas
        ..drawImageRect(
          shot.thumb,
          _bounds(shot.thumb),
          frame,
          Paint()..filterQuality = FilterQuality.medium,
        )
        ..drawRect(
          frame.inflate(1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = shot.notes.isEmpty && shot.doubt == null ? 1 : 4
            ..color = color,
        );
    }
  });
  await _save(sheet, path);
  sheet.dispose();
}

/// Список ошибок для человека и для сводки GitHub Actions.
void writeIndex(List<Album> albums) {
  final lines = <String>['# Снимки экранов', ''];
  for (final album in albums) {
    if (album.shots.isEmpty && album.failures.isEmpty) continue;
    final errors = album.layoutErrors.toSet();
    final failures = album.failures.toSet();
    lines
      ..add('## ${album.name}: ${album.title}')
      ..add('')
      ..add(
        'Снимков: ${album.shots.length}, ошибок раскладки: ${errors.length}, '
        'сбоев обхода: ${failures.length}.',
      )
      ..add('');
    void section(String title, Iterable<String> items) {
      if (items.isEmpty) return;
      lines
        ..add('### $title')
        ..add('');
      for (final item in items) {
        lines.add('- ${item.replaceAll(RegExp(r'\s+'), ' ')}');
      }
      lines.add('');
    }

    section('Ошибки раскладки', errors);
    section('Сбои обхода', failures);
    section('Снимки, перед которыми не удался шаг (экран может быть другим)', [
      for (final shot in album.shots)
        if (shot.doubt != null) '${shot.file}: после «${shot.doubt}»',
    ]);
  }
  File('${outputDir.path}/index.md')
    ..parent.createSync(recursive: true)
    ..writeAsStringSync('${lines.join('\n')}\n');
}

const _latin = {
  'а': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'д': 'd', 'е': 'e', 'ё': 'e',
  'ж': 'zh', 'з': 'z', 'и': 'i', 'й': 'y', 'к': 'k', 'л': 'l', 'м': 'm',
  'н': 'n', 'о': 'o', 'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u',
  'ф': 'f', 'х': 'h', 'ц': 'ts', 'ч': 'ch', 'ш': 'sh', 'щ': 'sch',
  'ъ': '', 'ы': 'y', 'ь': '', 'э': 'e', 'ю': 'yu', 'я': 'ya',
  '↓': '-down',
};

/// Имя файла латиницей: артефакт GitHub не принимает «?» и «:».
String _slug(String screen) {
  final latin = screen
      .toLowerCase()
      .split('')
      .map((char) => _latin[char] ?? char)
      .join()
      .replaceAll(RegExp('[^a-z0-9_]+'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  return latin.length > 60 ? latin.substring(0, 60) : latin;
}

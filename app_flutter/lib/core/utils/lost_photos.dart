import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'image_picker_service.dart';

/// Кто ждёт снимок.
enum PhotoTarget {
  order,
  portfolio,
  chat,
  passport,
  selfie;

  /// Документы: такой снимок либо вернулся владельцу, либо стёрт.
  bool get isKyc => this == passport || this == selfie;
}

/// Снимок, который ждали, когда Android закрыл приложение.
class LostPhoto {
  const LostPhoto({
    required this.target,
    required this.data,
    required this.path,
  });

  final PhotoTarget target;

  /// Что экран попросил сохранить рядом: набранное, адрес переписки.
  final Map<String, dynamic> data;

  /// null — сам снимок не нашёлся (не сняли или система его не отдала).
  final String? path;
}

/// Где взять результат выбора, до которого приложение не дожило.
abstract interface class LostPhotoSource {
  Future<String?> retrieve();
}

class DeviceLostPhotoSource implements LostPhotoSource {
  const DeviceLostPhotoSource();

  @override
  Future<String?> retrieve() async {
    // На iOS камера работает внутри приложения, и терять нечего.
    if (!Platform.isAndroid) return null;
    try {
      final lost = await ImagePicker().retrieveLostData();
      return lost.files?.firstOrNull?.path;
    } on PlatformException {
      return null;
    }
  }
}

/// Записывает, для чего открыта камера или галерея.
///
/// На слабом телефоне Android закрывает приложение, пока открыта камера.
/// Снимок система потом отдаёт, но кому он предназначался, не говорит. Запись
/// делается до открытия камеры и стирается, как только она вернулась: если при
/// запуске запись на месте, значит, приложение закрыли посреди съёмки.
class LostPhotos {
  LostPhotos(
    this._prefs, {
    this.source = const DeviceLostPhotoSource(),
    this.clock = DateTime.now,
  });

  static const _key = 'photo_request';

  /// Дольше этого человек уже не помнит, что снимал.
  static const _maxAge = Duration(minutes: 30);

  /// Android отдаёт снимок чуть позже, чем стартует приложение.
  static const _retryDelay = Duration(seconds: 1);

  final SharedPreferences _prefs;
  LostPhotoSource source;
  final DateTime Function() clock;

  /// Найденное при запуске, пока его не заберёт экран.
  LostPhoto? _found;

  /// Открыть камеру или галерею через [pick], помня, для чего. [owner] — чей
  /// снимок: другому человеку он не достанется.
  Future<String?> track(
    PhotoTarget target,
    Future<String?> Function() pick, {
    required String? owner,
    Map<String, dynamic> data = const {},
  }) async {
    await _prefs.setString(
      _key,
      jsonEncode({
        'target': target.name,
        'owner': owner,
        'at': clock().millisecondsSinceEpoch,
        'data': data,
      }),
    );
    try {
      return await pick();
    } finally {
      await _prefs.remove(_key);
    }
  }

  /// Разобрать прерванную съёмку. Чужой и старый снимок стирается.
  ///
  /// [onDocument] зовётся для снимка документа с началом съёмки: рядом могли
  /// остаться его необработанные копии.
  Future<LostPhoto?> recover({
    required String? owner,
    required Future<void> Function(DateTime since, Set<String> keep)
    onDocument,
  }) async {
    final request = _decode(_prefs.getString(_key));
    if (request == null) return null;
    await _prefs.remove(_key);
    var path = await source.retrieve();
    if (path == null) {
      await Future<void>.delayed(_retryDelay);
      path = await source.retrieve();
    }

    final (:target, owner: photoOwner, :at, :data) = request;
    final valid =
        photoOwner == owner && clock().difference(at).abs() <= _maxAge;
    if (!valid) {
      if (path != null) await _delete(path);
      if (target.isKyc) await onDocument(at, const {});
      return null;
    }
    if (path != null) {
      try {
        path = await compressImageTo300Kb(path);
      } on FileSystemException {
        path = null;
      }
    }
    if (target.isKyc) {
      await onDocument(at, {
        ?path,
        for (final value in data.values)
          if (value is String) value,
      });
    }
    return _found = LostPhoto(target: target, data: data, path: path);
  }

  /// Забрать найденное. Отдаётся один раз и только тому экрану, что просил.
  LostPhoto? take(Set<PhotoTarget> targets) {
    final found = _found;
    if (found == null || !targets.contains(found.target)) return null;
    _found = null;
    return found;
  }

  static ({
    PhotoTarget target,
    String? owner,
    DateTime at,
    Map<String, dynamic> data,
  })?
  _decode(String? raw) {
    if (raw == null) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return (
        target: PhotoTarget.values.byName(json['target'] as String),
        owner: json['owner'] as String?,
        at: DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
        data: json['data'] as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> _delete(String path) async {
    try {
      await File(path).delete();
    } on FileSystemException {
      // Уже стёрт.
    }
  }
}

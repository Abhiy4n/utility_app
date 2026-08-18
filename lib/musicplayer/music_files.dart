import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class FileOpResult {
  const FileOpResult({required this.ok, this.error, this.path, this.uri});

  final bool ok;
  final String? error;
  final String? path;
  final String? uri;
}

class MusicFiles {
  static const _channel = MethodChannel('com.example.finance_tracker/media');

  static Future<void> _ensureWriteAccess() async {
    if (!Platform.isAndroid) return;
    await Permission.storage.request();
  }

  static Future<FileOpResult> delete({String? uri, String? path}) async {
    await _ensureWriteAccess();
    if (!Platform.isAndroid) {
      return _deleteLocal(path);
    }
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'deleteAudio',
        {'uri': uri, 'path': path},
      );
      return _fromRaw(raw, fallbackPath: path, fallbackUri: uri);
    } on PlatformException catch (error) {
      return FileOpResult(
        ok: false,
        error: error.message ?? 'Could not delete this file.',
      );
    }
  }

  static Future<FileOpResult> rename({
    String? uri,
    String? path,
    required String title,
    required String artist,
  }) async {
    await _ensureWriteAccess();
    if (!Platform.isAndroid) {
      return _renameLocal(path: path, title: title);
    }
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'renameAudio',
        {
          'uri': uri,
          'path': path,
          'title': title,
          'artist': artist,
        },
      );
      return _fromRaw(raw, fallbackPath: path, fallbackUri: uri);
    } on PlatformException catch (error) {
      return FileOpResult(
        ok: false,
        error: error.message ?? 'Could not rename this file.',
      );
    }
  }

  static FileOpResult _fromRaw(
    Map<dynamic, dynamic>? raw, {
    String? fallbackPath,
    String? fallbackUri,
  }) {
    if (raw == null) {
      return const FileOpResult(ok: false, error: 'No response from the device.');
    }
    return FileOpResult(
      ok: raw['ok'] == true,
      error: raw['error'] as String?,
      path: (raw['path'] as String?) ?? fallbackPath,
      uri: (raw['uri'] as String?) ?? fallbackUri,
    );
  }

  static FileOpResult _deleteLocal(String? path) {
    if (path == null || path.isEmpty) {
      return const FileOpResult(ok: false, error: 'Missing file path.');
    }
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return const FileOpResult(ok: false, error: 'File not found.');
      }
      file.deleteSync();
      return FileOpResult(ok: true, path: path);
    } catch (_) {
      return const FileOpResult(ok: false, error: 'Could not delete this file.');
    }
  }

  static FileOpResult _renameLocal({String? path, required String title}) {
    if (path == null || path.isEmpty) {
      return const FileOpResult(ok: false, error: 'Missing file path.');
    }
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return const FileOpResult(ok: false, error: 'File not found.');
      }
      final dir = file.parent.path;
      final ext = _extension(path);
      final target = File('$dir/${_safeName(title)}$ext');
      if (target.path != file.path && target.existsSync()) {
        return const FileOpResult(
          ok: false,
          error: 'A file with that name already exists.',
        );
      }
      file.renameSync(target.path);
      return FileOpResult(ok: true, path: target.path);
    } catch (_) {
      return const FileOpResult(ok: false, error: 'Could not rename this file.');
    }
  }

  static String _extension(String path) {
    final index = path.lastIndexOf('.');
    if (index <= 0) return '';
    return path.substring(index);
  }

  static String _safeName(String title) {
    final trimmed = title.trim();
    final withoutExt = trimmed.replaceAll(
      RegExp(r'\.(mp3|m4a|aac|wav|ogg|flac)$', caseSensitive: false),
      '',
    );
    final cleaned = withoutExt.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    return cleaned.isEmpty ? 'Untitled' : cleaned;
  }
}

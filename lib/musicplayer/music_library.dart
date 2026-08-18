import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'track.dart';

const audioExtensions = {'.mp3', '.m4a', '.aac', '.wav', '.ogg', '.flac'};

class MusicLibrary {
  static const defaultMusicFolder = '/storage/emulated/0/Music';
  static const _channel = MethodChannel('com.example.finance_tracker/media');

  static Future<String> musicFolder() async {
    if (!Platform.isAndroid) return defaultMusicFolder;
    try {
      final external = await getExternalStorageDirectory();
      if (external != null) {
        final root = external.path.split('/Android/').first;
        return '$root/Music';
      }
    } catch (_) {}
    return defaultMusicFolder;
  }

  static Future<List<Track>> load() async {
    final tracks = <String, Track>{};
    await _fromMediaStore(tracks);
    await _fromFolders(tracks);

    final list = tracks.values.toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return list;
  }

  static Future<void> _fromMediaStore(Map<String, Track> tracks) async {
    if (!Platform.isAndroid) return;
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('queryAudio');
      if (raw == null) return;
      for (final item in raw) {
        if (item is! Map) continue;
        final path = item['path'] as String? ?? '';
        final uri = item['uri'] as String?;
        final key = path.isNotEmpty ? path : (uri ?? '');
        if (key.isEmpty) continue;
        final title = item['title'] as String? ?? '';
        final artist = item['artist'] as String?;
        final durationMs = int.tryParse(item['durationMs'] as String? ?? '');
        tracks[key] = Track(
          path: path.isNotEmpty ? path : key,
          title: title.isEmpty ? p.basenameWithoutExtension(path) : title,
          artist: (artist == null || artist.isEmpty || artist == '<unknown>')
              ? 'Unknown artist'
              : artist,
          uri: uri,
          albumId: item['albumId'] as String?,
          duration: durationMs == null || durationMs <= 0
              ? null
              : Duration(milliseconds: durationMs),
        );
      }
    } catch (_) {}
  }

  static Future<void> _fromFolders(Map<String, Track> tracks) async {
    for (final dirPath in await _candidateFolders()) {
      final dir = Directory(dirPath);
      if (!await dir.exists()) continue;
      try {
        await for (final entity in dir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is! File) continue;
          final ext = p.extension(entity.path).toLowerCase();
          if (!audioExtensions.contains(ext)) continue;
          tracks.putIfAbsent(
            entity.path,
            () => Track(
              path: entity.path,
              title: p.basenameWithoutExtension(entity.path),
            ),
          );
        }
      } catch (_) {}
    }
  }

  static Future<List<String>> _candidateFolders() async {
    final music = await musicFolder();
    final root = music.endsWith('/Music')
        ? music.substring(0, music.length - '/Music'.length)
        : '/storage/emulated/0';
    return {
      music,
      defaultMusicFolder,
      '$root/Download',
      '$root/Downloads',
      '$root/Music',
      '/sdcard/Music',
    }.toList();
  }
}

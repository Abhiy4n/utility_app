import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class RecentEntry {
  const RecentEntry({required this.key, this.positionMs = 0});

  final String key;
  final int positionMs;
}

class RecentsStore {
  static const _fileName = 'music_recents.json';

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File(p.join(dir.path, _fileName));
  }

  static Future<List<RecentEntry>> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const [];
      final raw = jsonDecode(await file.readAsString());
      if (raw is! List) return const [];
      return [
        for (final item in raw)
          if (item is Map)
            RecentEntry(
              key: (item['key'] as String?) ?? '',
              positionMs: (item['positionMs'] as num?)?.toInt() ?? 0,
            ),
      ].where((entry) => entry.key.isNotEmpty).toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> save(List<RecentEntry> entries) async {
    try {
      final file = await _file();
      await file.writeAsString(
        jsonEncode([
          for (final entry in entries)
            {'key': entry.key, 'positionMs': entry.positionMs},
        ]),
      );
    } catch (_) {}
  }
}

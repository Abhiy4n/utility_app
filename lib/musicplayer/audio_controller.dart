import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;

import 'music_files.dart';
import 'recents_store.dart';
import 'track.dart';

class AudioController extends ChangeNotifier {
  AudioController._() {
    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        skipNext();
      } else {
        notifyListeners();
      }
    });
    _player.positionStream.listen((_) => notifyListeners());
    _player.durationStream.listen((_) => notifyListeners());
  }

  static final AudioController instance = AudioController._();

  static const _maxRecents = 24;

  final AudioPlayer _player = AudioPlayer();
  final List<Track> _tracks = [];
  final List<Track> _recents = [];
  final Map<String, Duration> _resumeAt = {};
  int _index = 0;

  List<Track> get tracks => List.unmodifiable(_tracks);
  List<Track> get recents => List.unmodifiable(_recents);
  int get index => _index;
  Track? get current => _tracks.isEmpty ? null : _tracks[_index];
  bool get isPlaying => _player.playing;
  Duration get position => _player.position;
  Duration get duration => _player.duration ?? Duration.zero;
  bool get hasQueue => _tracks.isNotEmpty;

  Duration resumePosition(Track track) {
    if (current?.key == track.key) return position;
    return _resumeAt[track.key] ?? Duration.zero;
  }

  Duration displayDuration(Track track) {
    if (current?.key == track.key && duration > Duration.zero) return duration;
    return track.duration ?? Duration.zero;
  }

  Future<void> setLibrary(Iterable<Track> songs) async {
    final currentKey = current?.key;
    _tracks
      ..clear()
      ..addAll(songs);
    if (currentKey != null) {
      final next = _tracks.indexWhere((track) => track.key == currentKey);
      _index = next >= 0 ? next : 0;
    } else {
      _index = 0;
    }
    if (_tracks.isEmpty) {
      await _player.stop();
      _index = 0;
    }
    await _restoreRecents();
    notifyListeners();
  }

  Future<void> addTracks(Iterable<String> paths) async {
    for (final path in paths) {
      if (path.isEmpty) continue;
      if (_tracks.any((track) => track.path == path)) continue;
      _tracks.add(
        Track(
          path: path,
          title: p.basenameWithoutExtension(path),
        ),
      );
    }
    notifyListeners();
  }

  Future<void> playTrack(Track track) async {
    final index = _tracks.indexWhere((item) => item.key == track.key);
    if (index >= 0) await playAt(index);
  }

  Future<void> playAt(int index) async {
    if (index < 0 || index >= _tracks.length) return;
    await _stashCurrentPosition();
    _index = index;
    notifyListeners();
    final track = _tracks[index];
    final tag = mediaItemFor(track);
    try {
      final uri = track.uri;
      if (uri != null && uri.isNotEmpty) {
        await _player.setAudioSource(AudioSource.uri(Uri.parse(uri), tag: tag));
      } else {
        await _player.setFilePath(track.path, tag: tag);
      }
      final resume = _resumeAt[track.key];
      if (resume != null && resume > const Duration(seconds: 2)) {
        await _player.seek(resume);
      }
      await _player.play();
      await _remember(track);
    } catch (_) {
      await _player.setFilePath(track.path, tag: tag);
      await _player.play();
      await _remember(track);
    }
  }

  Future<void> play() async {
    if (!hasQueue) return;
    if (_player.audioSource == null) {
      await playAt(_index);
      return;
    }
    await _player.play();
  }

  Future<void> pause() async {
    if (_player.playing) {
      await _player.pause();
      await _stashCurrentPosition();
    }
  }

  Future<void> togglePlay() async {
    if (_player.playing) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> skipNext() async {
    if (_tracks.length < 2) {
      await _player.seek(Duration.zero);
      await _player.pause();
      notifyListeners();
      return;
    }
    await playAt((_index + 1) % _tracks.length);
  }

  Future<void> skipPrevious() async {
    if (_player.position > const Duration(seconds: 3)) {
      await _player.seek(Duration.zero);
      return;
    }
    if (_tracks.length < 2) {
      await _player.seek(Duration.zero);
      return;
    }
    await playAt((_index - 1 + _tracks.length) % _tracks.length);
  }

  Future<void> rewind() async {
    final next = _player.position - const Duration(seconds: 10);
    await _player.seek(next < Duration.zero ? Duration.zero : next);
  }

  Future<void> fastForward() async {
    final end = duration;
    final next = _player.position + const Duration(seconds: 10);
    await _player.seek(end == Duration.zero || next > end ? end : next);
  }

  Future<void> seek(Duration position) => _player.seek(position);

  Future<String?> renameTrack(Track track, {required String title, required String artist}) async {
    final index = _tracks.indexWhere((item) => item.key == track.key);
    if (index < 0) return 'Song not found.';
    final currentKey = current?.key;
    final wasPlaying = isPlaying && currentKey == track.key;
    final resume = wasPlaying ? position : resumePosition(track);

    if (wasPlaying) {
      await _player.pause();
    }

    final result = await MusicFiles.rename(
      uri: track.uri,
      path: track.path,
      title: title,
      artist: artist,
    );
    if (!result.ok) {
      if (wasPlaying) await _player.play();
      return result.error ?? 'Could not rename this file.';
    }

    final updated = track.copyWith(
      path: result.path ?? track.path,
      uri: result.uri ?? track.uri,
      title: title,
      artist: artist.isEmpty ? track.artist : artist,
    );
    _replaceTrack(track, updated);
    _sortKeepingCurrent(currentKey == track.key ? updated.key : currentKey);
    await _persistRecents();

    if (wasPlaying) {
      final nextIndex = _tracks.indexWhere((item) => item.key == updated.key);
      if (nextIndex >= 0) {
        _resumeAt[updated.key] = resume;
        await playAt(nextIndex);
      }
    } else {
      notifyListeners();
    }
    return null;
  }

  Future<String?> deleteTrack(Track track) async {
    final index = _tracks.indexWhere((item) => item.key == track.key);
    if (index < 0) return 'Song not found.';
    final wasCurrent = index == _index;
    final wasPlaying = wasCurrent && isPlaying;
    if (wasCurrent) {
      await _player.stop();
    }
    final result = await MusicFiles.delete(uri: track.uri, path: track.path);
    if (!result.ok) {
      if (wasPlaying) await playAt(index);
      return result.error ?? 'Could not delete this file.';
    }
    await removeAt(index, playNext: false);
    return null;
  }

  Future<void> removeAt(int index, {bool playNext = true}) async {
    if (index < 0 || index >= _tracks.length) return;
    final removing = _tracks[index];
    final removingCurrent = index == _index;
    _tracks.removeAt(index);
    _recents.removeWhere((track) => track.key == removing.key);
    _resumeAt.remove(removing.key);
    await _persistRecents();
    if (_tracks.isEmpty) {
      await _player.stop();
      _index = 0;
      notifyListeners();
      return;
    }
    if (index < _index) {
      _index -= 1;
    } else if (removingCurrent) {
      _index = _index.clamp(0, _tracks.length - 1);
      if (playNext) {
        await playAt(_index);
        return;
      }
      await _player.stop();
    }
    notifyListeners();
  }

  Future<void> removeRecent(Track track) async {
    _recents.removeWhere((item) => item.key == track.key);
    _resumeAt.remove(track.key);
    await _persistRecents();
    notifyListeners();
  }

  void _replaceTrack(Track oldTrack, Track updated) {
    final libraryIndex = _tracks.indexWhere((item) => item.key == oldTrack.key);
    if (libraryIndex >= 0) _tracks[libraryIndex] = updated;
    final recentIndex = _recents.indexWhere((item) => item.key == oldTrack.key);
    if (recentIndex >= 0) _recents[recentIndex] = updated;
    final resume = _resumeAt.remove(oldTrack.key);
    if (resume != null) _resumeAt[updated.key] = resume;
  }

  void _sortKeepingCurrent(String? currentKey) {
    _tracks.sort(
      (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    if (currentKey == null) return;
    final next = _tracks.indexWhere((item) => item.key == currentKey);
    if (next >= 0) _index = next;
  }

  MediaItem mediaItemFor(Track track) {
    return MediaItem(
      id: track.key,
      title: track.title,
      artist: track.artist,
      duration: track.duration,
    );
  }

  Future<void> _remember(Track track) async {
    _recents.removeWhere((item) => item.key == track.key);
    _recents.insert(0, track);
    if (_recents.length > _maxRecents) {
      _recents.removeRange(_maxRecents, _recents.length);
    }
    await _persistRecents();
    notifyListeners();
  }

  Future<void> _stashCurrentPosition() async {
    final track = current;
    if (track == null) return;
    _resumeAt[track.key] = position;
    await _persistRecents();
  }

  Future<void> _restoreRecents() async {
    final saved = await RecentsStore.load();
    _recents.clear();
    _resumeAt.clear();
    for (final entry in saved) {
      Track? match;
      for (final track in _tracks) {
        if (track.key == entry.key) {
          match = track;
          break;
        }
      }
      if (match == null) continue;
      _recents.add(match);
      if (entry.positionMs > 0) {
        _resumeAt[entry.key] = Duration(milliseconds: entry.positionMs);
      }
    }
  }

  Future<void> _persistRecents() {
    return RecentsStore.save([
      for (final track in _recents)
        RecentEntry(
          key: track.key,
          positionMs: _resumeAt[track.key]?.inMilliseconds ?? 0,
        ),
    ]);
  }

  @override
  void dispose() {
    final track = current;
    if (track != null) {
      _resumeAt[track.key] = position;
      RecentsStore.save([
        for (final item in _recents)
          RecentEntry(
            key: item.key,
            positionMs: _resumeAt[item.key]?.inMilliseconds ?? 0,
          ),
      ]);
    }
    _player.dispose();
    super.dispose();
  }
}

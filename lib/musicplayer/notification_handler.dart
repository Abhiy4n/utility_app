import 'package:audio_service/audio_service.dart';

import 'audio_controller.dart';

class PlayerNotificationHandler extends BaseAudioHandler with SeekHandler {
  PlayerNotificationHandler() {
    _audio.addListener(_publish);
    _publish();
  }

  final AudioController _audio = AudioController.instance;

  void _publish() {
    final track = _audio.current;
    if (track == null) {
      mediaItem.add(null);
      playbackState.add(
        PlaybackState(
          processingState: AudioProcessingState.idle,
          playing: false,
        ),
      );
      return;
    }

    mediaItem.add(_audio.mediaItemFor(track));
    playbackState.add(
      PlaybackState(
        controls: [
          MediaControl.rewind,
          _audio.isPlaying ? MediaControl.pause : MediaControl.play,
          MediaControl.fastForward,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: AudioProcessingState.ready,
        playing: _audio.isPlaying,
        updatePosition: _audio.position,
        bufferedPosition: _audio.position,
        speed: 1,
        queueIndex: _audio.index,
      ),
    );
  }

  @override
  Future<void> play() => _audio.play();

  @override
  Future<void> pause() => _audio.pause();

  @override
  Future<void> rewind() => _audio.rewind();

  @override
  Future<void> fastForward() => _audio.fastForward();

  @override
  Future<void> seek(Duration position) => _audio.seek(position);

  @override
  Future<void> stop() => _audio.pause();
}

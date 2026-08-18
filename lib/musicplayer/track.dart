class Track {
  const Track({
    required this.path,
    required this.title,
    this.artist = 'Unknown artist',
    this.uri,
    this.albumId,
    this.duration,
  });

  final String path;
  final String title;
  final String artist;
  final String? uri;
  final String? albumId;
  final Duration? duration;

  String get key => path.isNotEmpty ? path : (uri ?? title);

  Track copyWith({
    String? path,
    String? title,
    String? artist,
    String? uri,
    String? albumId,
    Duration? duration,
  }) {
    return Track(
      path: path ?? this.path,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      uri: uri ?? this.uri,
      albumId: albumId ?? this.albumId,
      duration: duration ?? this.duration,
    );
  }
}

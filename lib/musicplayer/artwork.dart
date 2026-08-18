import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ArtworkStore {
  static const _channel = MethodChannel('com.example.finance_tracker/media');
  static final Map<String, Uint8List?> _cache = {};

  static Future<Uint8List?> load(String? albumId) async {
    if (albumId == null || albumId.isEmpty || albumId == '0') return null;
    if (_cache.containsKey(albumId)) return _cache[albumId];
    try {
      final bytes = await _channel.invokeMethod<Uint8List>(
        'loadArtwork',
        albumId,
      );
      _cache[albumId] = bytes;
      return bytes;
    } catch (_) {
      _cache[albumId] = null;
      return null;
    }
  }
}

class TrackArtwork extends StatefulWidget {
  const TrackArtwork({
    super.key,
    required this.albumId,
    required this.size,
    required this.radius,
    this.fallbackColor = const Color(0xFFD8D8DE),
  });

  final String? albumId;
  final double size;
  final double radius;
  final Color fallbackColor;

  @override
  State<TrackArtwork> createState() => _TrackArtworkState();
}

class _TrackArtworkState extends State<TrackArtwork> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TrackArtwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.albumId != widget.albumId) _load();
  }

  Future<void> _load() async {
    final bytes = await ArtworkStore.load(widget.albumId);
    if (!mounted) return;
    setState(() => _bytes = bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.fallbackColor,
        borderRadius: BorderRadius.circular(widget.radius),
        image: _bytes == null
            ? null
            : DecorationImage(image: MemoryImage(_bytes!), fit: BoxFit.cover),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(widget.radius),
        border: Border.all(color: const Color(0x1A000000)),
      ),
      child: _bytes == null
          ? Icon(
              Icons.music_note_rounded,
              color: Colors.white.withValues(alpha: 0.72),
              size: widget.size * 0.36,
            )
          : null,
    );
  }
}

import 'dart:ui';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'artwork.dart';
import 'audio_access.dart';
import 'audio_controller.dart';
import 'music_library.dart';
import 'track.dart';

const _bg = Color(0xFFF7F7F8);
const _text = Color(0xFF1C1C1E);
const _muted = Color(0xFF8E8E93);

const _cardTints = [
  Color(0xFFE6E6EA),
  Color(0xFFF3E4C4),
  Color(0xFFE8D5C0),
  Color(0xFFD9E4EE),
  Color(0xFFE6DDE6),
  Color(0xFFDCE8DC),
];

class MusicPlayerApp extends StatefulWidget {
  const MusicPlayerApp({super.key});

  static Future<void> open(BuildContext context) {
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        fullscreenDialog: true,
        transitionDuration: const Duration(milliseconds: 420),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (context, animation, secondaryAnimation) {
          return const MusicPlayerApp();
        },
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  @override
  State<MusicPlayerApp> createState() => _MusicPlayerAppState();
}

class _MusicPlayerAppState extends State<MusicPlayerApp> {
  final AudioController _audio = AudioController.instance;
  bool _busy = false;
  String? _error;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _audio.addListener(_onAudio);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLibrary());
  }

  void _onAudio() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _audio.removeListener(_onAudio);
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
    super.dispose();
  }

  Future<void> _loadLibrary() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final allowed = await AudioAccess.request();
    if (!allowed) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Audio permission is needed to load songs from this phone.';
        });
      }
      return;
    }

    final songs = await MusicLibrary.load();
    await _audio.setLibrary(songs);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (songs.isEmpty) {
        _error = 'No songs found in Music. Try Add to pick files.';
      }
    });
  }

  Future<void> _addSongs() async {
    setState(() {
      _busy = true;
      _error = null;
    });

    final allowed = await AudioAccess.request();
    if (!allowed && mounted) {
      setState(() {
        _busy = false;
        _error = 'Audio permission is needed to load songs from this phone.';
      });
      return;
    }

    final musicFolder = await MusicLibrary.musicFolder();
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
      initialDirectory: musicFolder,
    );

    if (!mounted) return;
    if (result == null) {
      setState(() => _busy = false);
      return;
    }

    final paths = result.files
        .map((file) => file.path)
        .whereType<String>()
        .toList();
    await _audio.addTracks(paths);
    setState(() => _busy = false);
  }

  Future<void> _openProfileMenu() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD8D8DE),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.add_rounded, color: _text),
                  title: const Text('Add songs'),
                  onTap: () {
                    Navigator.pop(context);
                    _addSongs();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.folder_special_rounded, color: _text),
                  title: const Text('Scan Music folder'),
                  onTap: () {
                    Navigator.pop(context);
                    _loadLibrary();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.close_rounded, color: _text),
                  title: const Text('Close player'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.of(this.context).maybePop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openNowPlaying() {
    if (_audio.current == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bg,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => AnimatedBuilder(
        animation: _audio,
        builder: (context, _) => _NowPlayingSheet(audio: _audio),
      ),
    );
  }

  void _showRecentActions(Track track) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.play_arrow_rounded, color: _text),
                  title: const Text('Play'),
                  onTap: () {
                    Navigator.pop(context);
                    _audio.playTrack(track);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.remove_circle_outline_rounded, color: _text),
                  title: const Text('Remove from Recent'),
                  onTap: () {
                    Navigator.pop(context);
                    _audio.removeRecent(track);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editTrack(Track track) async {
    final titleController = TextEditingController(text: track.title);
    final artistController = TextEditingController(
      text: track.artist == 'Unknown artist' ? '' : track.artist,
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _EditTrackDialog(
        titleController: titleController,
        artistController: artistController,
      ),
    );
    final title = titleController.text.trim();
    final artist = artistController.text.trim();
    titleController.dispose();
    artistController.dispose();
    if (saved != true || !mounted) return;
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty.')),
      );
      return;
    }
    final error = await _audio.renameTrack(
      track,
      title: title,
      artist: artist,
    );
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _confirmDeleteTrack(Track track) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Delete this song?',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
        content: Text(
          '"${track.title}" will be deleted from this phone. This cannot be undone.',
          style: const TextStyle(color: _muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: _muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFD32F2F)),
            child: const Text(
              'Delete',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final error = await _audio.deleteTrack(track);
    if (error != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: _bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _text,
          brightness: Brightness.light,
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).apply(
          bodyColor: _text,
          displayColor: _text,
        ),
      ),
      child: Scaffold(
        backgroundColor: _bg,
        body: _busy && _audio.tracks.isEmpty
            ? const Center(child: CircularProgressIndicator(color: _text))
            : _audio.tracks.isEmpty
            ? _EmptyLibrary(
                busy: _busy,
                error: _error,
                onScan: _loadLibrary,
                onAdd: _addSongs,
              )
            : IndexedStack(
                index: _tab,
                children: [
                  _ListenNowPage(
                    audio: _audio,
                    error: _error,
                    onProfileTap: _openProfileMenu,
                    onOpenLibrary: () => setState(() => _tab = 1),
                    onCardPlay: (track) {
                      if (_audio.current?.key == track.key) {
                        _audio.togglePlay();
                      } else {
                        _audio.playTrack(track);
                      }
                    },
                    onMore: _showRecentActions,
                  ),
                  _LibraryPage(
                    audio: _audio,
                    busy: _busy,
                    onAdd: _addSongs,
                    onProfileTap: _openProfileMenu,
                    onEdit: _editTrack,
                    onDelete: _confirmDeleteTrack,
                  ),
                ],
              ),
        bottomNavigationBar: _audio.tracks.isEmpty
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_audio.current != null)
                    _MiniPlayer(
                      audio: _audio,
                      onOpen: _openNowPlaying,
                    ),
                  _BottomNav(
                    index: _tab,
                    onChanged: (index) => setState(() => _tab = index),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ListenNowPage extends StatelessWidget {
  const _ListenNowPage({
    required this.audio,
    required this.error,
    required this.onProfileTap,
    required this.onOpenLibrary,
    required this.onCardPlay,
    required this.onMore,
  });

  final AudioController audio;
  final String? error;
  final VoidCallback onProfileTap;
  final VoidCallback onOpenLibrary;
  final ValueChanged<Track> onCardPlay;
  final ValueChanged<Track> onMore;

  @override
  Widget build(BuildContext context) {
    final recents = audio.recents;
    final top = MediaQuery.paddingOf(context).top;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, top + 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Listen Now',
                        style: TextStyle(
                          fontSize: 34,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.2,
                        ),
                      ),
                    ),
                    _ProfileButton(onTap: onProfileTap),
                  ],
                ),
                if (error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    error!,
                    style: const TextStyle(color: Color(0xFFD32F2F), fontSize: 13),
                  ),
                ],
                const SizedBox(height: 28),
                const Text(
                  'Recent',
                  style: TextStyle(
                    fontSize: 22,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: recents.isEmpty
              ? _EmptyRecents(onBrowse: onOpenLibrary)
              : SizedBox(
                  height: 352,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    scrollDirection: Axis.horizontal,
                    itemCount: recents.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final track = recents[index];
                      return _RecentCard(
                        track: track,
                        audio: audio,
                        tint: _cardTints[track.key.hashCode.abs() % _cardTints.length],
                        onPlay: () => onCardPlay(track),
                        onMore: () => onMore(track),
                      );
                    },
                  ),
                ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({
    required this.track,
    required this.audio,
    required this.tint,
    required this.onPlay,
    required this.onMore,
  });

  final Track track;
  final AudioController audio;
  final Color tint;
  final VoidCallback onPlay;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final isCurrent = audio.current?.key == track.key;
    final total = audio.displayDuration(track);
    final played = audio.resumePosition(track);
    final remaining = total > played ? total - played : Duration.zero;
    final progress = total.inMilliseconds <= 0
        ? 0.0
        : (played.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

    return _PressScale(
      child: Container(
        width: MediaQuery.sizeOf(context).width * 0.78,
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
        decoration: BoxDecoration(
          color: tint,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onPlay,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: TrackArtwork(
                        albumId: track.albumId,
                        size: 176,
                        radius: 14,
                        fallbackColor:
                            Color.lerp(tint, const Color(0xFF9A9AA3), 0.22)!,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _text,
                        fontSize: 20,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF6C6C70),
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _PlayPill(
                      playing: isCurrent && audio.isPlaying,
                      progress: progress,
                      remaining: remaining.inMilliseconds > 0
                          ? remaining
                          : total,
                      onTap: onPlay,
                    ),
                  ),
                ),
                _MoreButton(onTap: onMore),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayPill extends StatelessWidget {
  const _PlayPill({
    required this.playing,
    required this.progress,
    required this.remaining,
    required this.onTap,
  });

  final bool playing;
  final double progress;
  final Duration remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _text,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: EdgeInsets.only(left: playing ? 0 : 1.5),
                  child: Icon(
                    playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 46,
                  height: 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Stack(
                      children: [
                        const ColoredBox(
                          color: Color(0x55FFFFFF),
                          child: SizedBox.expand(),
                        ),
                        FractionallySizedBox(
                          widthFactor: progress.clamp(0.04, 1),
                          child: const ColoredBox(
                            color: Colors.white,
                            child: SizedBox.expand(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _formatRemaining(remaining),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40,
      height: 40,
      child: IconButton(
        onPressed: onTap,
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.more_horiz_rounded, color: Color(0xFF6C6C70)),
      ),
    );
  }
}

class _EmptyRecents extends StatelessWidget {
  const _EmptyRecents({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 22),
        decoration: BoxDecoration(
          color: const Color(0xFFE6E6EA),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          children: [
            const Icon(Icons.history_rounded, size: 36, color: _muted),
            const SizedBox(height: 12),
            const Text(
              'Nothing recent yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Play a song from Library and it will show up here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: _muted, fontSize: 14, height: 1.35),
            ),
            const SizedBox(height: 16),
            _ScalePress(
              onTap: onBrowse,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: _text,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'Open Library',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryPage extends StatelessWidget {
  const _LibraryPage({
    required this.audio,
    required this.busy,
    required this.onAdd,
    required this.onProfileTap,
    required this.onEdit,
    required this.onDelete,
  });

  final AudioController audio;
  final bool busy;
  final VoidCallback onAdd;
  final VoidCallback onProfileTap;
  final ValueChanged<Track> onEdit;
  final ValueChanged<Track> onDelete;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, top + 18, 12, 12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Library',
                    style: TextStyle(
                      fontSize: 34,
                      height: 1.1,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.2,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: busy ? null : onAdd,
                  tooltip: 'Add songs',
                  icon: const Icon(Icons.add_rounded, color: _text),
                ),
                _ProfileButton(onTap: onProfileTap),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          sliver: SliverList.separated(
            itemCount: audio.tracks.length,
            separatorBuilder: (_, _) => const Padding(
              padding: EdgeInsets.only(left: 78, right: 8),
              child: Divider(height: 1, color: Color(0xFFE5E5EA)),
            ),
            itemBuilder: (context, index) {
              final track = audio.tracks[index];
              final selected = index == audio.index;
              return _LibraryTile(
                track: track,
                selected: selected,
                playing: selected && audio.isPlaying,
                onTap: () => audio.playAt(index),
                onEdit: () => onEdit(track),
                onDelete: () => onDelete(track),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LibraryTile extends StatelessWidget {
  const _LibraryTile({
    required this.track,
    required this.selected,
    required this.playing,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Track track;
  final bool selected;
  final bool playing;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              TrackArtwork(
                albumId: track.albumId,
                size: 52,
                radius: 8,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (playing)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: Icon(Icons.equalizer_rounded, color: _text, size: 20),
                ),
              IconButton(
                tooltip: 'Edit',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, color: _text, size: 20),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFD32F2F),
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditTrackDialog extends StatelessWidget {
  const _EditTrackDialog({
    required this.titleController,
    required this.artistController,
  });

  final TextEditingController titleController;
  final TextEditingController artistController;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text(
        'Edit song',
        style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: titleController,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Name',
              filled: true,
              fillColor: const Color(0xFFF2F2F7),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: artistController,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => Navigator.pop(context, true),
            decoration: InputDecoration(
              labelText: 'Artist',
              filled: true,
              fillColor: const Color(0xFFF2F2F7),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel', style: TextStyle(color: _muted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text(
            'Save',
            style: TextStyle(color: _text, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MiniPlayer extends StatelessWidget {
  const _MiniPlayer({required this.audio, required this.onOpen});

  final AudioController audio;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final current = audio.current!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.82),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: onOpen,
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                          children: [
                            TrackArtwork(
                              albumId: current.albumId,
                              size: 42,
                              radius: 8,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    current.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  Text(
                                    current.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: _muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ScalePress(
                      onTap: audio.togglePlay,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: _text,
                          shape: BoxShape.circle,
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: audio.isPlaying ? 0 : 1.5,
                          ),
                          child: Icon(
                            audio.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              _NavItem(
                selected: index == 0,
                label: 'Listen Now',
                onTap: () => onChanged(0),
                icon: _ListenNowIcon(selected: index == 0),
              ),
              _NavItem(
                selected: index == 1,
                label: 'Library',
                onTap: () => onChanged(1),
                icon: Icon(
                  Icons.filter_none_rounded,
                  size: 22,
                  color: index == 1 ? _text : _muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.selected,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: selected ? _text : _muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ListenNowIcon extends StatelessWidget {
  const _ListenNowIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: selected ? _text : Colors.transparent,
        shape: BoxShape.circle,
        border: selected ? null : Border.all(color: _muted, width: 1.6),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 1.5),
        child: Icon(
          Icons.play_arrow_rounded,
          size: 16,
          color: selected ? Colors.white : _muted,
        ),
      ),
    );
  }
}

class _NowPlayingSheet extends StatelessWidget {
  const _NowPlayingSheet({required this.audio});

  final AudioController audio;

  @override
  Widget build(BuildContext context) {
    final current = audio.current;
    if (current == null) return const SizedBox.shrink();
    final durationMs = audio.duration.inMilliseconds <= 0
        ? 1.0
        : audio.duration.inMilliseconds.toDouble();
    final position = audio.position.inMilliseconds
        .clamp(0, durationMs.toInt())
        .toDouble();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: const Color(0xFFD8D8DE),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 28),
            TrackArtwork(
              albumId: current.albumId,
              size: 260,
              radius: 18,
            ),
            const SizedBox(height: 28),
            Text(
              current.title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              current.artist,
              style: const TextStyle(color: _muted, fontSize: 16),
            ),
            const SizedBox(height: 18),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: _text,
                inactiveTrackColor: const Color(0xFFD8D8DE),
                thumbColor: _text,
              ),
              child: Slider(
                min: 0,
                max: durationMs,
                value: position,
                onChanged: (value) {
                  audio.seek(Duration(milliseconds: value.round()));
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatClock(audio.position),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    _formatClock(audio.duration),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  onPressed: audio.rewind,
                  iconSize: 30,
                  color: _text,
                  icon: const Icon(Icons.replay_10_rounded),
                ),
                IconButton(
                  onPressed: audio.skipPrevious,
                  iconSize: 36,
                  color: _text,
                  icon: const Icon(Icons.skip_previous_rounded),
                ),
                _ScalePress(
                  onTap: audio.togglePlay,
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: const BoxDecoration(
                      color: _text,
                      shape: BoxShape.circle,
                    ),
                    child: Padding(
                      padding: EdgeInsets.only(left: audio.isPlaying ? 0 : 2),
                      child: Icon(
                        audio.isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: audio.skipNext,
                  iconSize: 36,
                  color: _text,
                  icon: const Icon(Icons.skip_next_rounded),
                ),
                IconButton(
                  onPressed: audio.fastForward,
                  iconSize: 30,
                  color: _text,
                  icon: const Icon(Icons.forward_10_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({
    required this.busy,
    required this.error,
    required this.onScan,
    required this.onAdd,
  });

  final bool busy;
  final String? error;
  final VoidCallback onScan;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  color: const Color(0xFFE6E6EA),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(
                  Icons.library_music_rounded,
                  color: _text,
                  size: 42,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'No songs yet',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error ??
                    'Music Player looks in your Music folder first. Allow access, then scan the library.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: _muted, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: busy ? null : onScan,
                style: FilledButton.styleFrom(
                  backgroundColor: _text,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(200, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.folder_special_rounded),
                label: Text(busy ? 'Scanning…' : 'Scan Music folder'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: busy ? null : onAdd,
                child: const Text(
                  'Pick files instead',
                  style: TextStyle(color: _muted, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _ScalePress(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Color(0xFFFFD3C7), Color(0xFFBBC3FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(color: Color(0x1A000000), blurRadius: 0, spreadRadius: 1),
          ],
        ),
        child: const Icon(Icons.person_rounded, color: Color(0xFF5B3A42), size: 22),
      ),
    );
  }
}

class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});

  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _pressed = true),
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        curve: const Cubic(0.23, 1, 0.32, 1),
        child: widget.child,
      ),
    );
  }
}

class _ScalePress extends StatefulWidget {
  const _ScalePress({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  State<_ScalePress> createState() => _ScalePressState();
}

class _ScalePressState extends State<_ScalePress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1,
        duration: const Duration(milliseconds: 140),
        curve: const Cubic(0.23, 1, 0.32, 1),
        child: widget.child,
      ),
    );
  }
}

String _formatRemaining(Duration value) {
  if (value <= Duration.zero) return '0:00';
  if (value.inHours > 0) {
    final minutes = value.inMinutes.remainder(60);
    return minutes > 0 ? '${value.inHours}h ${minutes}m' : '${value.inHours}h';
  }
  if (value.inMinutes >= 10) return '${value.inMinutes}m';
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '${value.inMinutes}:$seconds';
}

String _formatClock(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  if (value.inHours > 0) return '${value.inHours}:$minutes:$seconds';
  return '$minutes:$seconds';
}

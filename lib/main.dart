import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/rust/frb_generated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  runApp(const RevoxMusicApp());
}

class RevoxMusicApp extends StatelessWidget {
  const RevoxMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'REVOX Music',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B7BFF),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF09090F),
        useMaterial3: true,
      ),
      home: const MusicHomePage(),
    );
  }
}

class MusicTrack {
  const MusicTrack({required this.path, required this.title});

  final String path;
  final String title;

  factory MusicTrack.fromPath(String path) => MusicTrack(
        path: path,
        title: p.basenameWithoutExtension(path),
      );

  Map<String, Object> toJson() => {'path': path, 'title': title};

  factory MusicTrack.fromJson(Map<String, dynamic> json) => MusicTrack(
        path: json['path'] as String,
        title: json['title'] as String,
      );
}

class MusicHomePage extends StatefulWidget {
  const MusicHomePage({super.key});

  @override
  State<MusicHomePage> createState() => _MusicHomePageState();
}

class _MusicHomePageState extends State<MusicHomePage> {
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _search = TextEditingController();
  final List<MusicTrack> _tracks = [];
  final Set<String> _favorites = {};
  final Map<String, List<String>> _playlists = {};
  StreamSubscription<PlayerState>? _playerSubscription;
  int _selectedTab = 0;
  int _currentIndex = -1;
  String? _selectedPlaylist;
  bool _loading = true;
  String? _message;

  MusicTrack? get _current =>
      _currentIndex >= 0 && _currentIndex < _tracks.length
          ? _tracks[_currentIndex]
          : null;

  @override
  void initState() {
    super.initState();
    _loadLibrary();
    _playerSubscription = _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed &&
          _currentIndex >= 0 &&
          _currentIndex + 1 < _tracks.length) {
        _playAt(_currentIndex + 1);
      }
    });
  }

  Future<void> _loadLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList('library_paths') ?? [];
    final favorites = prefs.getStringList('favorites') ?? [];
    final playlistJson = prefs.getString('playlists');
    if (!mounted) return;
    setState(() {
      _tracks
        ..clear()
        ..addAll(saved.where((path) => File(path).existsSync())
            .map(MusicTrack.fromPath));
      _favorites
        ..clear()
        ..addAll(favorites);
      if (playlistJson != null) {
        final decoded = jsonDecode(playlistJson) as Map<String, dynamic>;
        _playlists
          ..clear()
          ..addAll(decoded.map((key, value) => MapEntry(
                key,
                List<String>.from(value as List),
              )));
      }
      _loading = false;
    });
  }

  Future<void> _saveLibrary() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'library_paths',
      _tracks.map((track) => track.path).toList(),
    );
    await prefs.setStringList('favorites', _favorites.toList());
    await prefs.setString('playlists', jsonEncode(_playlists));
  }

  Future<void> _addMusic() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.audio);
      if (files.isEmpty) return;
      final added = <MusicTrack>[];
      for (final picked in files) {
        final sourcePath = picked.path;
        if (sourcePath == null || sourcePath.isEmpty) continue;
        var finalPath = sourcePath;
        if (Platform.isAndroid) {
          final directory = await getApplicationSupportDirectory();
          final musicDirectory = Directory(p.join(directory.path, 'music'));
          await musicDirectory.create(recursive: true);
          final safeName =
              '${DateTime.now().microsecondsSinceEpoch}_${p.basename(sourcePath)}';
          final destination = p.join(musicDirectory.path, safeName);
          final output = File(destination).openWrite();
          await output.addStream(picked.readAsByteStream());
          await output.close();
          finalPath = destination;
        }
        if (!_tracks.any((track) => track.path == finalPath)) {
          added.add(MusicTrack.fromPath(finalPath));
        }
      }
      if (added.isEmpty) return;
      setState(() {
        _tracks.addAll(added);
        _message = '${added.length} track(s) added to your offline library.';
      });
      await _saveLibrary();
    } catch (error) {
      if (mounted) setState(() => _message = 'Could not import files: $error');
    }
  }

  Future<void> _playAt(int index) async {
    if (index < 0 || index >= _tracks.length) return;
    final track = _tracks[index];
    try {
      await _player.setFilePath(track.path);
      if (!mounted) return;
      setState(() {
        _currentIndex = index;
        _message = null;
      });
      unawaited(_player.play());
    } catch (error) {
      if (mounted) {
        setState(() => _message = 'Cannot play ${track.title}: $error');
      }
    }
  }

  Future<void> _toggleFavorite(MusicTrack track) async {
    setState(() {
      if (!_favorites.add(track.path)) _favorites.remove(track.path);
    });
    await _saveLibrary();
  }

  Future<void> _removeTrack(MusicTrack track) async {
    final wasCurrent = _current?.path == track.path;
    final removedIndex = _tracks.indexWhere((item) => item.path == track.path);
    setState(() {
      _tracks.removeWhere((item) => item.path == track.path);
      _favorites.remove(track.path);
      for (final items in _playlists.values) {
        items.remove(track.path);
      }
      if (wasCurrent) {
        _currentIndex = -1;
        unawaited(_player.stop());
      } else if (removedIndex >= 0 && removedIndex < _currentIndex) {
        _currentIndex -= 1;
      }
    });
    if (Platform.isAndroid) {
      final file = File(track.path);
      if (await file.exists()) await file.delete();
    }
    await _saveLibrary();
  }

  Future<void> _createPlaylist() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New playlist'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Playlist name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty || _playlists.containsKey(name)) return;
    setState(() => _playlists[name] = []);
    await _saveLibrary();
  }

  Future<void> _addToPlaylist(MusicTrack track) async {
    if (_playlists.isEmpty) {
      await _createPlaylist();
      if (_playlists.isEmpty) return;
    }
    if (!mounted) return;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Add to playlist'),
        children: _playlists.keys
            .map((key) => SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, key),
                  child: Text(key),
                ))
            .toList(),
      ),
    );
    if (name == null) return;
    setState(() {
      final list = _playlists[name]!;
      if (!list.contains(track.path)) list.add(track.path);
    });
    await _saveLibrary();
  }

  List<MusicTrack> get _visibleTracks {
    final query = _search.text.trim().toLowerCase();
    Iterable<MusicTrack> result = _tracks;
    if (_selectedTab == 2) {
      result = result.where((track) => _favorites.contains(track.path));
    } else if (_selectedTab == 3) {
      final paths = _playlists[_selectedPlaylist] ?? const <String>[];
      result = result.where((track) => paths.contains(track.path));
    }
    if (query.isNotEmpty) {
      result = result.where((track) => track.title.toLowerCase().contains(query));
    }
    return result.toList();
  }

  @override
  void dispose() {
    _playerSubscription?.cancel();
    _search.dispose();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['Home', 'Library', 'Favorites', 'Playlists'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('REVOX Music',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Import music',
            onPressed: _addMusic,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search your music',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: const Color(0xFF171522),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: List.generate(tabs.length, (index) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Text(tabs[index]),
                          selected: _selectedTab == index,
                          onSelected: (_) => setState(() => _selectedTab = index),
                        ),
                      );
                    }),
                  ),
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(_message!,
                        style: const TextStyle(color: Colors.orangeAccent)),
                  ),
                Expanded(child: _buildTrackList()),
                if (_current != null) _buildPlayerBar(),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _selectedTab == 3 ? _createPlaylist : _addMusic,
        icon: Icon(_selectedTab == 3 ? Icons.playlist_add : Icons.library_add),
        label: Text(_selectedTab == 3 ? 'New playlist' : 'Add music'),
      ),
    );
  }

  Widget _buildTrackList() {
    if (_selectedTab == 3 && _selectedPlaylist == null) {
      if (_playlists.isEmpty) {
        return const Center(child: Text('Create a playlist to get started.'));
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 100),
        children: _playlists.entries.map((entry) {
          return ListTile(
            leading: const Icon(Icons.queue_music, color: Color(0xFFB8A2FF)),
            title: Text(entry.key),
            subtitle: Text('${entry.value.length} tracks'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => setState(() => _selectedPlaylist = entry.key),
          );
        }).toList(),
      );
    }
    final tracks = _visibleTracks;
    if (tracks.isEmpty) {
      final emptyState = Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.library_music_outlined,
                  size: 56, color: Color(0xFF9B7BFF)),
              const SizedBox(height: 14),
              Text(_tracks.isEmpty
                  ? 'Your offline library is empty'
                  : 'No music found here'),
              const SizedBox(height: 8),
              const Text('Import audio files from your device to start listening.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60)),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _addMusic,
                icon: const Icon(Icons.add),
                label: const Text('Import music'),
              ),
            ],
          ),
        ),
      );
      if (_selectedTab == 3) {
        return Column(
          children: [
            ListTile(
              leading: const Icon(Icons.arrow_back),
              title: Text(_selectedPlaylist ?? 'Playlists'),
              onTap: () => setState(() => _selectedPlaylist = null),
            ),
            Expanded(child: emptyState),
          ],
        );
      }
      return emptyState;
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
      itemCount: tracks.length + (_selectedTab == 3 ? 1 : 0),
      itemBuilder: (context, index) {
        if (_selectedTab == 3 && index == 0) {
          return ListTile(
            leading: const Icon(Icons.arrow_back),
            title: Text(_selectedPlaylist ?? 'Playlists'),
            onTap: () => setState(() => _selectedPlaylist = null),
          );
        }
        final track = tracks[index - (_selectedTab == 3 ? 1 : 0)];
        final active = _current?.path == track.path;
        return ListTile(
          onTap: () => _playAt(_tracks.indexOf(track)),
          leading: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFF211B35),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(active ? Icons.equalizer : Icons.music_note,
                color: const Color(0xFFB8A2FF)),
          ),
          title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(active ? 'Now playing' : 'On this device',
              style: const TextStyle(color: Colors.white54)),
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'favorite') _toggleFavorite(track);
              if (value == 'playlist') _addToPlaylist(track);
              if (value == 'remove') _removeTrack(track);
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'favorite',
                child: Text(_favorites.contains(track.path)
                    ? 'Remove from favorites'
                    : 'Add to favorites'),
              ),
              const PopupMenuItem(
                  value: 'playlist', child: Text('Add to playlist')),
              const PopupMenuItem(
                  value: 'remove', child: Text('Remove from library')),
            ],
            icon: Icon(
              _favorites.contains(track.path)
                  ? Icons.favorite
                  : Icons.more_vert,
              color: _favorites.contains(track.path)
                  ? Colors.pinkAccent
                  : null,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPlayerBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF171522),
        border: Border(top: BorderSide(color: Color(0xFF39304F))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.album, color: Color(0xFFB8A2FF), size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Text(_current!.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              StreamBuilder<PlayerState>(
                stream: _player.playerStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return IconButton(
                    onPressed: () => playing ? _player.pause() : _player.play(),
                    icon: Icon(playing ? Icons.pause : Icons.play_arrow,
                        size: 32),
                  );
                },
              ),
              IconButton(
                onPressed:
                    _currentIndex > 0 ? () => _playAt(_currentIndex - 1) : null,
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton(
                onPressed: _currentIndex + 1 < _tracks.length
                    ? () => _playAt(_currentIndex + 1)
                    : null,
                icon: const Icon(Icons.skip_next),
              ),
            ],
          ),
          StreamBuilder<Duration?>(
            stream: _player.durationStream,
            builder: (context, durationSnapshot) {
              final duration = durationSnapshot.data ?? Duration.zero;
              return StreamBuilder<Duration>(
                stream: _player.positionStream,
                builder: (context, positionSnapshot) {
                  final position = positionSnapshot.data ?? Duration.zero;
                  final max = duration.inMilliseconds.toDouble();
                  final value = max <= 0
                      ? 0.0
                      : position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble();
                  return Slider(
                    value: value,
                    max: max <= 0 ? 1 : max,
                    onChanged: max <= 0
                        ? null
                        : (next) => _player.seek(
                              Duration(milliseconds: next.round()),
                            ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

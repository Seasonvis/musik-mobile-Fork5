import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/collection_models.dart';
import '../../data/models/models.dart';
import '../../domain/playback/playback_controller.dart';
import '../../providers/catalog_providers.dart';
import '../../providers/providers.dart';
import '../../widgets/auth_artwork.dart';
import '../../widgets/nord.dart';

class PlaylistDetailPage extends ConsumerStatefulWidget {
  const PlaylistDetailPage({super.key, required this.playlistId});

  final int playlistId;

  @override
  ConsumerState<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends ConsumerState<PlaylistDetailPage> {
  MusikPlaylist? _playlist;
  String? _error;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final body = await ref
          .read(musikApiProvider)!
          .playlist(widget.playlistId);
      if (!mounted) return;
      setState(() {
        _playlist = MusikPlaylist.fromJson(body);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  Future<void> _play({bool radio = false, int startIndex = 0}) async {
    try {
      final playback = ref.read(playbackControllerProvider.notifier);
      if (radio) {
        await playback.radioFromPlaylist(widget.playlistId);
      } else {
        await playback.playPlaylist(widget.playlistId, startIndex: startIndex);
      }
      if (mounted) context.go('/player');
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _remove(PlaylistTrack track) async {
    try {
      await ref
          .read(musikApiProvider)!
          .playlistRemoveItem(widget.playlistId, track.itemId);
      await _load();
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _reorder(int oldIndex, int newIndex) async {
    final playlist = _playlist;
    if (playlist == null) return;
    final tracks = [...playlist.tracks];
    final item = tracks.removeAt(oldIndex);
    tracks.insert(newIndex, item);
    setState(() {
      _playlist = MusikPlaylist(
        id: playlist.id,
        name: playlist.name,
        type: playlist.type,
        description: playlist.description,
        coverTrackId: playlist.coverTrackId,
        trackCount: tracks.length,
        tracks: tracks,
        allowDuplicates: playlist.allowDuplicates,
      );
    });
    try {
      await ref
          .read(musikApiProvider)!
          .playlistReorder(
            widget.playlistId,
            tracks.map((track) => track.itemId).toList(),
          );
    } catch (error) {
      _message('$error');
      await _load();
    }
  }

  Future<void> _addTracks() async {
    final catalog = await ref.read(libraryCatalogProvider.future);
    if (!mounted) return;
    final ids = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _TrackPicker(tracks: catalog.tracks),
    );
    if (ids == null || ids.isEmpty) return;
    try {
      final result = await ref
          .read(musikApiProvider)!
          .playlistAddTracks(widget.playlistId, ids);
      _message(
        'Добавлено ${result['added'] ?? ids.length}, пропущено ${result['skipped'] ?? 0}',
      );
      await _load();
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _appendQueue() async {
    final sessionId = ref.read(playbackControllerProvider).sessionId;
    if (sessionId == null) {
      _message('Сначала запусти радио');
      return;
    }
    try {
      await ref
          .read(musikApiProvider)!
          .playlistAppendQueue(widget.playlistId, sessionId);
      _message('Очередь добавлена');
      await _load();
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _duplicate() async {
    try {
      final copy = await ref
          .read(musikApiProvider)!
          .playlistDuplicate(widget.playlistId);
      _message('Копия создана');
      if (!mounted) return;
      final id = (copy['id'] as num?)?.toInt();
      if (id != null) context.pushReplacement('/playlist/$id');
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить плейлист?'),
        content: Text('«${_playlist?.name ?? ''}» будет удалён.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(musikApiProvider)!.playlistDelete(widget.playlistId);
      if (mounted) context.pop();
    } catch (error) {
      _message('$error');
    }
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final playlist = _playlist;
    return Scaffold(
      appBar: AppBar(
        title: Text(playlist?.name ?? 'Плейлист'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'duplicate':
                  _duplicate();
                case 'delete':
                  _delete();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'duplicate', child: Text('Создать копию')),
              PopupMenuItem(value: 'delete', child: Text('Удалить')),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: _load,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            )
          : playlist == null
          ? const SizedBox.shrink()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: NordSurface(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            AuthArtwork(
                              pathOrUrl: playlist.coverTrackId == null
                                  ? null
                                  : '/api/artwork/${playlist.coverTrackId}',
                              size: 72,
                              borderRadius: 14,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    playlist.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${playlist.tracks.length} треков · ${playlist.smart ? 'умный' : 'обычный'}',
                                    style: const TextStyle(
                                      color: MusikColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: playlist.tracks.isEmpty
                                    ? null
                                    : _play,
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('Играть'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: playlist.tracks.isEmpty
                                    ? null
                                    : () => _play(radio: true),
                                icon: const Icon(Icons.radio_rounded),
                                label: const Text('Радио'),
                              ),
                            ),
                          ],
                        ),
                        if (playlist.editable) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _addTracks,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Добавить'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _appendQueue,
                                  icon: const Icon(Icons.playlist_add_rounded),
                                  label: const Text('Очередь'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: playlist.tracks.isEmpty
                      ? const Center(
                          child: Text(
                            'Плейлист пуст',
                            style: TextStyle(color: MusikColors.muted),
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                          itemCount: playlist.tracks.length,
                          onReorderItem: playlist.editable
                              ? _reorder
                              : (_, _) {},
                          buildDefaultDragHandles: playlist.editable,
                          itemBuilder: (context, index) {
                            final item = playlist.tracks[index];
                            return ListTile(
                              key: ValueKey(item.itemId),
                              onTap: item.track.id <= 0
                                  ? null
                                  : () => _play(startIndex: index),
                              leading: AuthArtwork(
                                pathOrUrl: item.track.artworkPath,
                                size: 46,
                                borderRadius: 9,
                              ),
                              title: Text(
                                item.track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                item.track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: MusikColors.muted,
                                ),
                              ),
                              trailing: playlist.editable
                                  ? IconButton(
                                      tooltip: 'Убрать',
                                      onPressed: () => _remove(item),
                                      icon: const Icon(Icons.close_rounded),
                                    )
                                  : null,
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class _TrackPicker extends StatefulWidget {
  const _TrackPicker({required this.tracks});

  final List<Track> tracks;

  @override
  State<_TrackPicker> createState() => _TrackPickerState();
}

class _TrackPickerState extends State<_TrackPicker> {
  final _query = TextEditingController();
  final _selected = <int>{};

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim().toLowerCase();
    final tracks = widget.tracks
        .where((track) {
          if (query.isEmpty) return true;
          return '${track.artist} ${track.title} ${track.album ?? ''}'
              .toLowerCase()
              .contains(query);
        })
        .take(500)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('Выбрать треки · ${_selected.length}'),
        actions: [
          TextButton(
            onPressed: _selected.isEmpty
                ? null
                : () => Navigator.pop(context, _selected.toList()),
            child: const Text('Добавить'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Артист, трек или альбом…',
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                final selected = _selected.contains(track.id);
                return CheckboxListTile(
                  value: selected,
                  onChanged: (_) {
                    setState(() {
                      if (selected) {
                        _selected.remove(track.id);
                      } else {
                        _selected.add(track.id);
                      }
                    });
                  },
                  secondary: AuthArtwork(
                    pathOrUrl: track.artworkPath,
                    size: 42,
                    borderRadius: 8,
                  ),
                  title: Text(track.title, maxLines: 1),
                  subtitle: Text(track.artist, maxLines: 1),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

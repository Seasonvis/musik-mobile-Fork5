import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/collection_models.dart';
import '../../domain/playback/playback_controller.dart';
import '../../providers/providers.dart';
import '../../widgets/auth_artwork.dart';
import '../../widgets/nord.dart';

class PlaylistsView extends ConsumerStatefulWidget {
  const PlaylistsView({super.key});

  @override
  ConsumerState<PlaylistsView> createState() => _PlaylistsViewState();
}

class _PlaylistsViewState extends ConsumerState<PlaylistsView> {
  List<MusikPlaylist> _items = const [];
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
      final api = ref.read(musikApiProvider);
      if (api == null) throw Exception('API ещё не готов');
      final response = await api.playlists();
      final raw = response['playlists'];
      final items = <MusikPlaylist>[];
      if (raw is List) {
        for (final row in raw) {
          if (row is Map) {
            items.add(MusikPlaylist.fromJson(Map<String, dynamic>.from(row)));
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _items = items;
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

  Future<void> _create() async {
    final name = await _askName(context, 'Новый плейлист');
    if (name == null || name.trim().isEmpty) return;
    try {
      final created = await ref
          .read(musikApiProvider)!
          .playlistCreate(name: name.trim());
      await _load();
      if (!mounted) return;
      final id = (created['id'] as num?)?.toInt();
      if (id != null) context.push('/playlist/$id');
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _copySource(bool favorites) async {
    try {
      final api = ref.read(musikApiProvider)!;
      await (favorites ? api.playlistFromFavorites() : api.playlistFromLater());
      await _load();
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _play(MusikPlaylist playlist) async {
    try {
      await ref
          .read(playbackControllerProvider.notifier)
          .playPlaylist(playlist.id);
      if (mounted) context.go('/player');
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
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        key: const PageStorageKey('playlists'),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          NordEntrance(
            child: NordSurface(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Свои списки музыки',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Создавай вручную или собери список из «Любимого» и «Потом».',
                    style: TextStyle(color: MusikColors.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _create,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Новый плейлист'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _copySource(true),
                          child: const Text('Из любимого'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _copySource(false),
                          child: const Text('Из «Потом»'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            Text(_error!, style: const TextStyle(color: MusikColors.danger)),
          ],
          const SizedBox(height: 20),
          if (_items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 34),
              child: Text(
                'Плейлистов пока нет',
                textAlign: TextAlign.center,
                style: TextStyle(color: MusikColors.muted),
              ),
            ),
          for (final playlist in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: NordPressedScale(
                child: NordSurface(
                  radius: 16,
                  child: ListTile(
                    onTap: () => context.push('/playlist/${playlist.id}'),
                    leading: AuthArtwork(
                      pathOrUrl: playlist.coverTrackId == null
                          ? null
                          : '/api/artwork/${playlist.coverTrackId}',
                      size: 52,
                      borderRadius: 11,
                    ),
                    title: Text(
                      playlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${playlist.trackCount} треков · ${playlist.smart ? 'умный' : 'обычный'}',
                      style: const TextStyle(color: MusikColors.muted),
                    ),
                    trailing: IconButton.filledTonal(
                      tooltip: 'Играть',
                      onPressed: () => _play(playlist),
                      icon: const Icon(Icons.play_arrow_rounded),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<String?> _askName(BuildContext context, String title) async {
  final controller = TextEditingController();
  final value = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 120,
        decoration: const InputDecoration(labelText: 'Название'),
        onSubmitted: (value) => Navigator.pop(context, value),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Создать'),
        ),
      ],
    ),
  );
  controller.dispose();
  return value;
}

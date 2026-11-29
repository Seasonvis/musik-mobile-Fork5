import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models/models.dart';
import '../../providers/catalog_providers.dart';
import '../../providers/providers.dart';
import '../../widgets/auth_artwork.dart';

class TrashView extends ConsumerStatefulWidget {
  const TrashView({super.key});

  @override
  ConsumerState<TrashView> createState() => _TrashViewState();
}

class _TrashViewState extends ConsumerState<TrashView> {
  final _search = TextEditingController();
  Timer? _debounce;
  List<Track> _tracks = const [];
  String? _error;
  var _loading = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final body = await ref
          .read(musikApiProvider)!
          .trash(query: _search.text.trim());
      final items = <Track>[];
      for (final row in body['tracks'] as List? ?? const []) {
        if (row is Map) {
          items.add(Track.fromJson(Map<String, dynamic>.from(row)));
        }
      }
      if (!mounted) return;
      setState(() {
        _tracks = items;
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

  void _searchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 280), _load);
  }

  Future<void> _restore(Track track) async {
    try {
      await ref.read(musikApiProvider)!.trashRestore(track.id);
      ref.invalidate(libraryCatalogProvider);
      await _load();
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _restoreAll() async {
    try {
      await ref.read(musikApiProvider)!.trashRestoreAll();
      ref.invalidate(libraryCatalogProvider);
      await _load();
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _purge(Track track) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить навсегда?'),
        content: Text(
          'Файл «${track.artist} — ${track.title}» будет физически удалён с сервера. Отменить это действие нельзя.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MusikColors.danger,
              foregroundColor: MusikColors.fg,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(musikApiProvider)!.trashPurge(track.id);
      await _load();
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => _searchChanged(),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Трек, альбом или артист…',
                    isDense: true,
                  ),
                ),
              ),
              if (_tracks.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Восстановить всё',
                  onPressed: _restoreAll,
                  icon: const Icon(Icons.restore_rounded),
                ),
              ],
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Удалённые треки хранятся 14 дней',
              style: TextStyle(color: MusikColors.muted, fontSize: 12),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(child: Text(_error!, textAlign: TextAlign.center))
              : _tracks.isEmpty
              ? RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    children: const [
                      SizedBox(height: 100),
                      Icon(
                        Icons.delete_sweep_outlined,
                        size: 50,
                        color: MusikColors.muted,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Корзина пуста',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: MusikColors.muted),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                    itemCount: _tracks.length,
                    itemBuilder: (context, index) {
                      final track = _tracks[index];
                      return ListTile(
                        leading: AuthArtwork(
                          pathOrUrl: track.artworkPath,
                          size: 48,
                          borderRadius: 9,
                        ),
                        title: Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [
                            track.artist,
                            if (track.album != null) track.album,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: MusikColors.muted),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'restore') _restore(track);
                            if (value == 'purge') _purge(track);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'restore',
                              child: Text('Восстановить'),
                            ),
                            PopupMenuItem(
                              value: 'purge',
                              child: Text('Удалить навсегда'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

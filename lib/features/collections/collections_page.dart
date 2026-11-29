import 'package:flutter/material.dart';

import 'library_map_view.dart';
import 'playlists_view.dart';
import 'trash_view.dart';

class CollectionsPage extends StatefulWidget {
  const CollectionsPage({super.key});

  @override
  State<CollectionsPage> createState() => _CollectionsPageState();
}

class _CollectionsPageState extends State<CollectionsPage> {
  var _section = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Коллекция')),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.queue_music_rounded),
                  label: Text('Плейлисты'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.bubble_chart_outlined),
                  label: Text('Карта'),
                ),
                ButtonSegment(
                  value: 2,
                  icon: Icon(Icons.delete_outline_rounded),
                  label: Text('Корзина'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (value) {
                setState(() => _section = value.first);
              },
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _section,
              children: const [PlaylistsView(), LibraryMapView(), TrashView()],
            ),
          ),
        ],
      ),
    );
  }
}

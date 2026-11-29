import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models/collection_models.dart';
import '../../data/models/models.dart';
import '../../domain/playback/playback_controller.dart';
import '../../providers/catalog_providers.dart';
import '../../providers/providers.dart';

class LibraryMapView extends ConsumerStatefulWidget {
  const LibraryMapView({super.key});

  @override
  ConsumerState<LibraryMapView> createState() => _LibraryMapViewState();
}

class _LibraryMapViewState extends ConsumerState<LibraryMapView>
    with AutomaticKeepAliveClientMixin {
  static const _sceneSize = Size(1200, 1200);
  final _transform = TransformationController();
  LibraryMapDocument? _document;
  Map<int, Track> _tracks = const {};
  Set<int> _selected = const {};
  String _genre = '';
  String? _error;
  var _loading = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        ref.read(musikApiProvider)!.libraryMap(),
        ref.read(libraryCatalogProvider.future),
      ]);
      final document = LibraryMapDocument.fromJson(
        Map<String, dynamic>.from(results[0] as Map),
      );
      final catalog = results[1] as LibraryCatalog;
      if (!mounted) return;
      setState(() {
        _document = document;
        _tracks = {for (final track in catalog.tracks) track.id: track};
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  List<LibraryMapPoint> get _visiblePoints {
    final document = _document;
    if (document == null) return const [];
    if (_genre.isEmpty) return document.points;
    final index = document.genres.indexOf(_genre);
    return document.points.where((point) => point.genreIndex == index).toList();
  }

  _MapProjection get _projection => _MapProjection(_visiblePoints, _sceneSize);

  void _fit() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final viewport = box.size;
    final scale = math
        .min(
          viewport.width / _sceneSize.width,
          viewport.height / _sceneSize.height,
        )
        .clamp(0.25, 1.0);
    final x = (viewport.width - _sceneSize.width * scale) / 2;
    final y = (viewport.height - _sceneSize.height * scale) / 2;
    _transform.value = Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..scaleByDouble(scale, scale, scale, 1);
  }

  void _selectAt(Offset position) {
    final points = _visiblePoints;
    if (points.isEmpty) return;
    final projection = _projection;
    LibraryMapPoint? nearest;
    var distance = double.infinity;
    for (final point in points) {
      final d = (projection.offset(point) - position).distanceSquared;
      if (d < distance) {
        distance = d;
        nearest = point;
      }
    }
    if (nearest == null || distance > 44 * 44) return;
    setState(() {
      _selected = {nearest!.trackId, ...nearest.neighbours};
    });
  }

  Future<void> _play({bool shuffle = false}) async {
    final ids = _selected.where(_tracks.containsKey).toList();
    if (ids.isEmpty) return;
    if (shuffle) ids.shuffle();
    try {
      await ref.read(playbackControllerProvider.notifier).playBody({
        'track_ids': ids,
        'name': 'С карты · ${ids.length}',
      });
      if (mounted) context.go('/player');
    } catch (error) {
      _message('$error');
    }
  }

  Future<void> _radio() async {
    final seed = _selected.where(_tracks.containsKey).firstOrNull;
    if (seed == null) return;
    try {
      await ref
          .read(playbackControllerProvider.notifier)
          .startRadio(seed: seed);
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
    super.build(context);
    final document = _document;
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    if (document == null || !document.ready || document.points.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: const [
            SizedBox(height: 100),
            Icon(
              Icons.bubble_chart_outlined,
              size: 58,
              color: MusikColors.muted,
            ),
            SizedBox(height: 12),
            Text(
              'Карта ещё не построена',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
            ),
            SizedBox(height: 6),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Запусти построение UMAP на сервере после расчёта CLAP-векторов.',
                textAlign: TextAlign.center,
                style: TextStyle(color: MusikColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    final selectedTracks = _selected
        .map((id) => _tracks[id])
        .whereType<Track>()
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _genre,
                  isDense: true,
                  decoration: const InputDecoration(labelText: 'Жанр'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Все жанры')),
                    ...document.genres.map(
                      (genre) => DropdownMenuItem(
                        value: genre,
                        child: Text(genre, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _genre = value ?? '';
                      _selected = const {};
                    });
                    WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Вписать карту',
                onPressed: _fit,
                icon: const Icon(Icons.center_focus_strong_rounded),
              ),
              IconButton(
                tooltip: 'Обновить',
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: ClipRect(
            child: InteractiveViewer(
              transformationController: _transform,
              minScale: 0.18,
              maxScale: 5,
              boundaryMargin: const EdgeInsets.all(300),
              constrained: false,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => _selectAt(details.localPosition),
                child: SizedBox.fromSize(
                  size: _sceneSize,
                  child: CustomPaint(
                    painter: _LibraryMapPainter(
                      document: document,
                      points: _visiblePoints,
                      projection: _projection,
                      selected: _selected,
                      currentTrackId: ref.watch(
                        playbackControllerProvider.select(
                          (state) => state.current?.id,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: MusikMotion.normal,
          child: selectedTracks.isEmpty
              ? const SizedBox.shrink()
              : DecoratedBox(
                  decoration: const BoxDecoration(
                    color: MusikColors.surfaceStrong,
                    border: Border(top: BorderSide(color: MusikColors.line)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            selectedTracks.length == 1
                                ? '${selectedTracks.first.artist} — ${selectedTracks.first.title}'
                                : 'Зона: ${selectedTracks.length} треков',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _play,
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: const Text('Играть'),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton.filledTonal(
                                tooltip: 'Перемешать',
                                onPressed: () => _play(shuffle: true),
                                icon: const Icon(Icons.shuffle_rounded),
                              ),
                              const SizedBox(width: 4),
                              IconButton.filledTonal(
                                tooltip: 'Радио из зоны',
                                onPressed: _radio,
                                icon: const Icon(Icons.radio_rounded),
                              ),
                              IconButton(
                                tooltip: 'Сбросить',
                                onPressed: () => setState(() {
                                  _selected = const {};
                                }),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class _MapProjection {
  _MapProjection(List<LibraryMapPoint> points, this.size)
    : minX = points.isEmpty
          ? 0
          : points.map((point) => point.x).reduce(math.min),
      maxX = points.isEmpty
          ? 1
          : points.map((point) => point.x).reduce(math.max),
      minY = points.isEmpty
          ? 0
          : points.map((point) => point.y).reduce(math.min),
      maxY = points.isEmpty
          ? 1
          : points.map((point) => point.y).reduce(math.max);

  final Size size;
  final double minX;
  final double maxX;
  final double minY;
  final double maxY;

  Offset offset(LibraryMapPoint point) => fromCoordinates(point.x, point.y);

  Offset fromCoordinates(double x, double y) {
    const pad = 65.0;
    final nx = maxX == minX ? 0.5 : (x - minX) / (maxX - minX);
    final ny = maxY == minY ? 0.5 : (y - minY) / (maxY - minY);
    return Offset(
      pad + nx * (size.width - pad * 2),
      pad + ny * (size.height - pad * 2),
    );
  }
}

class _LibraryMapPainter extends CustomPainter {
  const _LibraryMapPainter({
    required this.document,
    required this.points,
    required this.projection,
    required this.selected,
    required this.currentTrackId,
  });

  final LibraryMapDocument document;
  final List<LibraryMapPoint> points;
  final _MapProjection projection;
  final Set<int> selected;
  final int? currentTrackId;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF10151D),
    );
    final byId = {for (final point in points) point.trackId: point};
    final edgePaint = Paint()
      ..color = MusikColors.accent.withValues(alpha: 0.10)
      ..strokeWidth = 0.8;
    var edges = 0;
    for (final point in points) {
      for (final neighbourId in point.neighbours.take(3)) {
        final neighbour = byId[neighbourId];
        if (neighbour == null || neighbour.trackId <= point.trackId) continue;
        canvas.drawLine(
          projection.offset(point),
          projection.offset(neighbour),
          edgePaint,
        );
        if (++edges > 1800) break;
      }
      if (edges > 1800) break;
    }

    const palette = [
      Color(0xFF88C0D0),
      Color(0xFF81A1C1),
      Color(0xFFB48EAD),
      Color(0xFFA3BE8C),
      Color(0xFFEBCB8B),
      Color(0xFFD08770),
      Color(0xFF5E81AC),
    ];
    for (final point in points) {
      final active = selected.contains(point.trackId);
      final current = currentTrackId == point.trackId;
      final color = point.genreIndex >= 0
          ? palette[point.genreIndex % palette.length]
          : MusikColors.accent;
      if (active || current) {
        canvas.drawCircle(
          projection.offset(point),
          current ? 14 : 11,
          Paint()..color = color.withValues(alpha: 0.20),
        );
      }
      canvas.drawCircle(
        projection.offset(point),
        current
            ? 6.5
            : active
            ? 5.5
            : 3.2,
        Paint()..color = current ? MusikColors.fg : color,
      );
    }

    for (final label in document.labels) {
      final offset = projection.fromCoordinates(label.x, label.y);
      final painter = TextPainter(
        text: TextSpan(
          text: label.name,
          style: const TextStyle(
            color: MusikColors.fgSoft,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black, blurRadius: 8)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 180);
      painter.paint(canvas, offset - Offset(painter.width / 2, 28));
    }
  }

  @override
  bool shouldRepaint(covariant _LibraryMapPainter oldDelegate) =>
      oldDelegate.document != document ||
      oldDelegate.points != points ||
      oldDelegate.selected != selected ||
      oldDelegate.currentTrackId != currentTrackId;
}

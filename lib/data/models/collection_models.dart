import 'models.dart';

int _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

double _double(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

class MusikPlaylist {
  const MusikPlaylist({
    required this.id,
    required this.name,
    required this.type,
    this.description,
    this.coverTrackId,
    this.trackCount = 0,
    this.tracks = const [],
    this.allowDuplicates = false,
  });

  final int id;
  final String name;
  final String type;
  final String? description;
  final int? coverTrackId;
  final int trackCount;
  final List<PlaylistTrack> tracks;
  final bool allowDuplicates;

  bool get editable => type == 'manual';
  bool get smart => type == 'smart';

  factory MusikPlaylist.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'];
    final tracks = <PlaylistTrack>[];
    if (rawTracks is List) {
      for (final item in rawTracks) {
        if (item is Map) {
          tracks.add(PlaylistTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return MusikPlaylist(
      id: _int(json['id']),
      name: (json['name'] ?? '').toString(),
      type: (json['type'] ?? 'manual').toString(),
      description: json['description']?.toString(),
      coverTrackId: json['cover_track_id'] == null
          ? null
          : _int(json['cover_track_id']),
      trackCount: _int(json['track_count'] ?? tracks.length),
      tracks: tracks,
      allowDuplicates: json['allow_duplicates'] == true,
    );
  }
}

class PlaylistTrack {
  const PlaylistTrack({
    required this.itemId,
    required this.position,
    required this.track,
    this.unresolved = false,
  });

  final String itemId;
  final int position;
  final Track track;
  final bool unresolved;

  factory PlaylistTrack.fromJson(Map<String, dynamic> json) => PlaylistTrack(
    itemId: (json['item_id'] ?? json['track_id'] ?? '').toString(),
    position: _int(json['position']),
    track: Track(
      id: _int(json['track_id']),
      title: (json['title'] ?? json['unresolved_title'] ?? 'Не найден')
          .toString(),
      artist: (json['artist'] ?? json['unresolved_artist'] ?? '').toString(),
      album: json['album']?.toString(),
      duration: json['duration'] == null ? null : _double(json['duration']),
    ),
    unresolved: json['unresolved'] == true,
  );
}

class LibraryMapDocument {
  const LibraryMapDocument({
    required this.ready,
    required this.total,
    required this.genres,
    required this.points,
    required this.labels,
    required this.transitions,
    this.method,
    this.updatedAt,
  });

  final bool ready;
  final int total;
  final List<String> genres;
  final List<LibraryMapPoint> points;
  final List<LibraryMapLabel> labels;
  final List<LibraryMapTransition> transitions;
  final String? method;
  final String? updatedAt;

  factory LibraryMapDocument.fromJson(Map<String, dynamic> json) {
    final genres = (json['genres'] as List? ?? const [])
        .map((value) => value.toString())
        .toList();
    final points = <LibraryMapPoint>[];
    for (final row in json['points'] as List? ?? const []) {
      if (row is List && row.length >= 4) {
        points.add(LibraryMapPoint.fromList(row));
      }
    }
    final labels = <LibraryMapLabel>[];
    for (final row in json['labels'] as List? ?? const []) {
      if (row is Map) {
        labels.add(LibraryMapLabel.fromJson(Map<String, dynamic>.from(row)));
      }
    }
    final transitions = <LibraryMapTransition>[];
    for (final row in json['transitions'] as List? ?? const []) {
      if (row is List && row.length >= 3) {
        transitions.add(
          LibraryMapTransition(
            from: _int(row[0]),
            to: _int(row[1]),
            count: _int(row[2]),
          ),
        );
      }
    }
    return LibraryMapDocument(
      ready: json['ready'] == true,
      total: _int(json['total']),
      genres: genres,
      points: points,
      labels: labels,
      transitions: transitions,
      method: json['method']?.toString(),
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class LibraryMapPoint {
  const LibraryMapPoint({
    required this.trackId,
    required this.x,
    required this.y,
    required this.genreIndex,
    required this.neighbours,
  });

  final int trackId;
  final double x;
  final double y;
  final int genreIndex;
  final List<int> neighbours;

  factory LibraryMapPoint.fromList(List<dynamic> row) => LibraryMapPoint(
    trackId: _int(row[0]),
    x: _double(row[1]),
    y: _double(row[2]),
    genreIndex: _int(row[3]),
    neighbours: row.skip(4).map(_int).where((value) => value > 0).toList(),
  );
}

class LibraryMapLabel {
  const LibraryMapLabel({
    required this.id,
    required this.name,
    required this.color,
    required this.x,
    required this.y,
    required this.trackIds,
  });

  final String id;
  final String name;
  final String color;
  final double x;
  final double y;
  final List<int> trackIds;

  factory LibraryMapLabel.fromJson(Map<String, dynamic> json) =>
      LibraryMapLabel(
        id: (json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        color: (json['color'] ?? '').toString(),
        x: _double(json['x']),
        y: _double(json['y']),
        trackIds: (json['track_ids'] as List? ?? const [])
            .map(_int)
            .where((value) => value > 0)
            .toList(),
      );
}

class LibraryMapTransition {
  const LibraryMapTransition({
    required this.from,
    required this.to,
    required this.count,
  });

  final int from;
  final int to;
  final int count;
}

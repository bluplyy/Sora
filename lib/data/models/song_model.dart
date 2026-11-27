import 'dart:typed_data';

class SoraSong {
  final int id;
  final String title;
  final String artist;
  final String album;
  final int durationMs;
  final String? uri;
  final String? data; // local file path
  final String extension;
  final int? size;
  final Uint8List? artworkBytes;
  final int? dateAdded;

  const SoraSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    this.uri,
    this.data,
    this.extension = 'mp3',
    this.size,
    this.artworkBytes,
    this.dateAdded,
  });

  String get fileName {
    if (data != null && data!.isNotEmpty) {
      final parts = data!.split(RegExp(r'[/\\]'));
      if (parts.isNotEmpty && parts.last.isNotEmpty) {
        return parts.last;
      }
    }
    final cleanTitle = title.trim().isEmpty ? 'audio_$id' : title.trim();
    return '$cleanTitle.$extension';
  }

  String get folderName {
    if (data != null && data!.isNotEmpty) {
      final parts = data!.split(RegExp(r'[/\\]'));
      if (parts.length >= 2 && parts[parts.length - 2].isNotEmpty) {
        return parts[parts.length - 2];
      }
    }
    return 'Local Audio';
  }

  String get folderPath {
    if (data != null && data!.isNotEmpty) {
      final idx = data!.lastIndexOf(RegExp(r'[/\\]'));
      if (idx > 0) return data!.substring(0, idx);
    }
    return '/Local';
  }

  String get audioFormatBadge {
    final ext = extension.toUpperCase().replaceAll('.', '');
    if (ext == 'FLAC') return 'FLAC';
    if (ext == 'WAV' || ext == 'AIFF' || ext == 'DSD') return '24-BIT';
    if (ext == 'ALAC' || ext == 'M4A') return 'LOSSLESS';
    if (ext.isEmpty) return 'AUDIO';
    return ext;
  }
}

class SoraPlaylist {
  final String id;
  final String name;
  final List<int> songIds;

  const SoraPlaylist({
    required this.id,
    required this.name,
    required this.songIds,
  });

  SoraPlaylist copyWith({String? name, List<int>? songIds}) {
    return SoraPlaylist(
      id: id,
      name: name ?? this.name,
      songIds: songIds ?? this.songIds,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'songIds': songIds};

  factory SoraPlaylist.fromJson(Map<String, dynamic> json) => SoraPlaylist(
    id: json['id'] as String,
    name: json['name'] as String,
    songIds: (json['songIds'] as List<dynamic>).map((e) => e as int).toList(),
  );
}

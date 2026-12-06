/// One downloadable speech model (spec §6.4 `assets/models.json`).
class ModelSpec {
  final String id, lang, url, sha256, license;
  final int sizeMb;

  /// A name people understand ("Standard", "More accurate"), and one line on when to pick it.
  final String label, note;

  /// File names (basenames) to pull out of the archive.
  final List<String> files;
  const ModelSpec({
    required this.id,
    required this.lang,
    required this.url,
    required this.sha256,
    required this.sizeMb,
    required this.license,
    required this.files,
    this.label = '',
    this.note = '',
  });

  /// Whisper roles for the speech engine, found by file name (encoder / decoder / tokens).
  Map<String, String> get sttFiles => {
        for (final f in files)
          if (f.contains('encoder'))
            'encoder': f
          else if (f.contains('decoder'))
            'decoder': f
          else if (f.contains('tokens'))
            'tokens': f,
      };

  factory ModelSpec.fromJson(Map<String, dynamic> j) => ModelSpec(
        id: j['id'] as String,
        lang: j['lang'] as String,
        url: j['url'] as String,
        sha256: (j['sha256'] as String).toLowerCase(),
        sizeMb: j['sizeMb'] as int,
        license: j['license'] as String,
        files: List<String>.from(j['files'] as List),
        label: j['label'] as String? ?? '',
        note: j['note'] as String? ?? '',
      );
}

/// The speech models the app knows (assets/models.json). The first is the standard one that
/// setup installs; the others are optional downloads.
class ModelCatalog {
  ModelCatalog(this.specs) : assert(specs.isNotEmpty);
  factory ModelCatalog.fromJson(List<dynamic> list) => ModelCatalog([
        for (final j in list)
          ModelSpec.fromJson(Map<String, dynamic>.from(j as Map)),
      ]);
  final List<ModelSpec> specs;

  ModelSpec get standard => specs.first;
  ModelSpec? byId(String? id) => specs.where((s) => s.id == id).firstOrNull;

  /// The model to use: the chosen one if it is installed, otherwise the standard one.
  ModelSpec pick(String? chosenId, bool Function(ModelSpec) installed) {
    final c = byId(chosenId);
    return c != null && installed(c) ? c : standard;
  }
}

class ModelIntegrityException implements Exception {
  final String message;
  const ModelIntegrityException(this.message);
  @override
  String toString() => 'ModelIntegrityException: $message';
}

class ModelCancelled implements Exception {
  const ModelCancelled();
}

/// Set `cancelled` from the UI; the download keeps its partial file for resume.
class CancelToken {
  bool cancelled = false;
}

enum ModelPhase { downloading, verifying, extracting, done }

import 'dart:io';
import 'dart:isolate';
import 'package:crypto/crypto.dart';
import 'model_spec.dart';
import 'tar_extractor.dart';

typedef ModelProgress = void Function(ModelPhase phase, int done, int total);

/// Download (resumable) -> verify SHA-256 (refuse on mismatch) -> extract wanted
/// files -> remove the archive. One-time network use (spec §3).
class ModelManager {
  ModelManager(this.spec, this.root, {HttpClient? client})
      : _client = client ?? HttpClient();
  final ModelSpec spec;
  final Directory root;
  final HttpClient _client;

  Directory get dir => Directory('${root.path}/${spec.id}');
  File get _partial => File('${root.path}/${spec.id}.download');
  File get _marker => File('${dir.path}/.verified');

  String path(String file) => '${dir.path}/$file';

  /// True only if every file exists and the marker records this exact archive hash.
  bool get installed =>
      _marker.existsSync() &&
      _marker.readAsStringSync().trim() == spec.sha256 &&
      spec.files.every((f) => File(path(f)).existsSync());

  Future<void> ensureInstalled(
      {ModelProgress? onProgress, CancelToken? cancel}) async {
    if (installed) return;
    var read = 0;
    await root.create(recursive: true);
    await _download(onProgress, cancel);

    final size = _partial.lengthSync();
    onProgress?.call(ModelPhase.verifying, 0, size);
    final digest = (await sha256
            .bind(_partial.openRead().map((chunk) {
              read += chunk.length;
              if (read * 100 ~/ size != (read - chunk.length) * 100 ~/ size) {
                onProgress?.call(ModelPhase.verifying, read, size);
              }
              return chunk;
            }))
            .first)
        .toString();
    if (digest != spec.sha256) {
      await _partial
          .delete(); // corrupt or tampered: refuse, start clean next time
      throw ModelIntegrityException('SHA-256 mismatch for ${spec.id}');
    }

    onProgress?.call(ModelPhase.extracting, 0, size);
    if (dir.existsSync()) await dir.delete(recursive: true);
    // bzip2 decoding is CPU-heavy (about 1 minute for the 160 MB archive and several for the
    // 636 MB one on a phone): keep it off the UI isolate. Only plain values and a SendPort
    // cross the isolate boundary; progress comes back as [read, total] messages.
    final port = ReceivePort();
    final sub = port.listen((m) {
      final l = m as List;
      onProgress?.call(ModelPhase.extracting, l[0] as int, l[1] as int);
    });
    try {
      await _extractInIsolate(
          _partial.path, dir.path, spec.files.toSet(), port.sendPort);
    } catch (_) {
      if (dir.existsSync()) await dir.delete(recursive: true);
      rethrow;
    } finally {
      // let progress messages already sent arrive before closing
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      port.close();
    }
    await _marker.writeAsString(spec.sha256);
    await _partial.delete();
    onProgress?.call(ModelPhase.done, 1, 1);
  }

  /// Runs the extractor on its own isolate. Kept in a static function on purpose: a closure
  /// sent to an isolate carries every variable of the scope it was made in, and the
  /// download's scope holds futures and stream callbacks that cannot cross (seen on the 0.9.4
  /// emulator run). Here the scope holds only strings, a set of strings and a SendPort.
  static Future<void> _extractInIsolate(
          String archive, String dest, Set<String> wanted, SendPort send) =>
      Isolate.run(() => TarBz2Extractor.extract(
          File(archive), Directory(dest), wanted,
          onProgress: (r, t) => send.send([r, t])));

  Future<void> _download(ModelProgress? onProgress, CancelToken? cancel) async {
    var have = _partial.existsSync() ? _partial.lengthSync() : 0;
    final req = await _client.getUrl(Uri.parse(spec.url));
    if (have > 0) req.headers.set(HttpHeaders.rangeHeader, 'bytes=$have-');
    final res = await req.close();

    if (res.statusCode == 416) {
      // Server says our partial is already the whole file; verification decides.
      await res.drain<void>();
      return;
    }
    if (res.statusCode != 200 && res.statusCode != 206) {
      await res.drain<void>();
      throw HttpException('download failed: HTTP ${res.statusCode}');
    }
    final resumed = res.statusCode == 206;
    if (!resumed) have = 0; // server ignored Range: start over
    final total = have + (res.contentLength >= 0 ? res.contentLength : 0);
    final sink =
        _partial.openSync(mode: resumed ? FileMode.append : FileMode.write);
    var got = have;
    try {
      await for (final chunk in res) {
        if (cancel?.cancelled ?? false) throw const ModelCancelled();
        sink.writeFromSync(chunk);
        got += chunk.length;
        onProgress?.call(ModelPhase.downloading, got, total);
        // Honour a cancel requested from the progress callback immediately.
        if (cancel?.cancelled ?? false) throw const ModelCancelled();
      }
    } finally {
      sink.closeSync(); // partial stays on disk so a retry resumes
    }
  }
}

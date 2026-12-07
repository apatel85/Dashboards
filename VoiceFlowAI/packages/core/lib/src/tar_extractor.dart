import 'dart:io';
import 'package:archive/archive.dart';
import 'model_spec.dart';

/// Streams a .tar.bz2 and writes only the wanted files (by basename) into
/// [dest]. Memory stays small (bzip2 is decoded lazily, tar entries are copied
/// in chunks). Entry paths are never used for output, so `../` tricks in an
/// archive cannot write outside [dest].
///
/// It stops as soon as every wanted file is written: the small.en archive keeps 1.35 GB of
/// files, and the ones the app needs end about 58% of the way in. [onProgress] gets the
/// compressed bytes read so far and the archive size (about every 1%).
class TarBz2Extractor {
  static Future<void> extract(File archive, Directory dest, Set<String> wanted,
      {void Function(int read, int total)? onProgress}) async {
    await dest.create(recursive: true);
    final total = archive.lengthSync();
    final input = InputFileStream(archive.path);
    final tar = BZip2Decoder().decodeLazy(input);
    final found = <String>{};
    String? longName;
    var lastReported = -1;
    void report() {
      if (onProgress == null || total == 0) return;
      final pct = input.position * 100 ~/ total;
      if (pct != lastReported) {
        lastReported = pct;
        onProgress(input.position, total);
      }
    }

    try {
      while (!tar.isEOS && found.length < wanted.length) {
        report();
        final header = tar.readBytes(512).toUint8List();
        if (header.length < 512) break;
        if (header.every((b) => b == 0)) break; // end-of-archive block
        var name = _str(header, 0, 100);
        final prefix = _str(header, 345, 155);
        if (prefix.isNotEmpty) name = '$prefix/$name';
        final size = int.tryParse(_str(header, 124, 12).trim(), radix: 8) ?? 0;
        final type = header[156] == 0 ? 0x30 : header[156];
        final padded = (size + 511) ~/ 512 * 512;

        if (type == 0x4c /* 'L' GNU long name */) {
          longName = _str(tar.readBytes(size).toUint8List(), 0, size);
          tar.skip(padded - size);
          continue;
        }
        if (type == 0x78 || type == 0x67 /* pax headers */) {
          tar.skip(padded);
          continue;
        }
        if (longName != null) {
          name = longName;
          longName = null;
        }
        final base = name.split('/').last;
        if (type == 0x30 && wanted.contains(base) && !found.contains(base)) {
          final tmp = File('${dest.path}/$base.part');
          final sink = tmp.openSync(mode: FileMode.write);
          try {
            var left = size;
            while (left > 0) {
              final n = left < 1 << 20 ? left : 1 << 20;
              sink.writeFromSync(tar.readBytes(n).toUint8List());
              left -= n;
              report();
            }
          } finally {
            sink.closeSync();
          }
          tar.skip(padded - size);
          await tmp.rename('${dest.path}/$base');
          found.add(base);
        } else {
          _skip(tar, padded, report);
        }
      }
    } finally {
      await input.close();
    }
    final missing = wanted.difference(found);
    if (missing.isNotEmpty) {
      throw ModelIntegrityException(
          'archive is missing: ${missing.join(', ')}');
    }
  }

  /// Skips [n] decoded bytes in steps, so progress keeps moving through large unwanted files.
  static void _skip(InputStream tar, int n, void Function() report) {
    var left = n;
    while (left > 0 && !tar.isEOS) {
      final step = left < 8 << 20 ? left : 8 << 20;
      tar.skip(step);
      left -= step;
      report();
    }
  }

  static String _str(List<int> b, int off, int len) {
    var end = off;
    while (end < off + len && end < b.length && b[end] != 0) {
      end++;
    }
    return String.fromCharCodes(b.sublist(off, end));
  }
}

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;

/// Copies the tiny bundled demo books (see `assets/books/`) into the
/// application support directory so that the seeded demo library actually
/// opens in the reader instead of pointing at dead `demo://` paths.
///
/// The copy is idempotent: a file is (re)written only when it is missing or
/// its byte length diverges from the asset size recorded at build time.
class DemoBookLibrary {
  DemoBookLibrary(
    this.directory, {
    Future<Uint8List> Function(String asset)? assetLoader,
  }) : _assetLoader = assetLoader ?? _loadAsset;

  /// Asset key → asset path in the bundle.
  static const assets = <String, String>{
    'epub-a': 'assets/books/demo_paper_houses.epub',
    'epub-b': 'assets/books/demo_northern_garden.epub',
    'fb2': 'assets/books/demo_night_sky.fb2',
    'pdf': 'assets/books/demo_water_lines.pdf',
  };

  final Directory directory;
  final Future<Uint8List> Function(String asset) _assetLoader;

  static Future<Uint8List> _loadAsset(String asset) async {
    final data = await rootBundle.load(asset);
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  /// Ensures every demo file exists in [directory] and returns a map of
  /// asset key → absolute file path.
  Future<Map<String, String>> ensureDemoFiles() async {
    await directory.create(recursive: true);
    final result = <String, String>{};
    for (final entry in assets.entries) {
      final assetPath = entry.value;
      final target = File(p.join(directory.path, p.basename(assetPath)));
      final bytes = await _assetLoader(assetPath);
      final currentLength = await target.exists() ? await target.length() : -1;
      if (currentLength != bytes.length) {
        await target.writeAsBytes(bytes, flush: true);
      }
      result[entry.key] = target.path;
    }
    return result;
  }
}

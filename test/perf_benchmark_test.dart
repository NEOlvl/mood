import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/import/book_import_service.dart';
import 'package:mood/data/import/book_import_worker.dart';
import 'package:mood/data/reader/fb2_to_epub.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:path/path.dart' as p;

/// Wall-clock measurements for the heavy book pipelines on the
/// Python-generated performance corpus (TZ §6: books of 5+ MB must not
/// block the UI; these numbers measure the worker-isolate cost itself).
///
/// The assertions are intentionally loose sanity bounds — the printed
/// timings are the actual deliverable and are reported in the stage notes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const corpusDir = 'test/fixtures/corpus';

  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('mood-perf-test');
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('performance corpus timings', () async {
    final epubSource = File(p.join(corpusDir, 'perf_big.epub'));
    final fb2Source = File(p.join(corpusDir, 'perf_big.fb2'));
    expect(
      epubSource.existsSync(),
      isTrue,
      reason: 'run tool/generate_corpus.py',
    );
    expect(
      fb2Source.existsSync(),
      isTrue,
      reason: 'run tool/generate_corpus.py',
    );
    final epubBytes = await epubSource.length();
    final fb2Bytes = await fb2Source.length();
    expect(
      epubBytes,
      greaterThan(5 * 1024 * 1024),
      reason: 'EPUB must be 5MB+',
    );

    final epub = File(p.join(tempDirectory.path, 'perf_big.epub'));
    await epub.writeAsBytes(await epubSource.readAsBytes());
    final fb2 = File(p.join(tempDirectory.path, 'perf_big.fb2'));
    await fb2.writeAsBytes(await fb2Source.readAsBytes());

    // 1. SHA-256 hashing of the 5MB+ EPUB (as run inside the import isolate).
    var watch = Stopwatch()..start();
    final hash = await compute(hashFileDigest, epub.path);
    watch.stop();
    final hashMs = watch.elapsedMilliseconds;
    expect(hash, isNotEmpty);

    // 2. EPUB inspection (metadata parse) of the 5MB+ multi-chapter EPUB.
    watch = Stopwatch()..start();
    final metadata = await compute(
      inspectBookFile,
      BookInspectionRequest(
        path: epub.path,
        format: BookFormat.epub,
        fallbackTitle: 'perf',
      ),
    );
    watch.stop();
    final inspectMs = watch.elapsedMilliseconds;
    expect(metadata.totalLocations, 0);
    expect(metadata.title, 'Большая книга');

    // 3. FB2 -> EPUB conversion of the 2.5MB FB2 corpus book.
    final outputPath = p.join(tempDirectory.path, 'out', 'perf_big.epub');
    watch = Stopwatch()..start();
    final result = await Isolate.run(
      () => convertFb2ToEpub(
        Fb2ConversionRequest(inputPath: fb2.path, outputPath: outputPath),
      ),
    );
    watch.stop();
    final convertMs = watch.elapsedMilliseconds;
    expect(File(result.outputPath).existsSync(), isTrue);

    // ignore: avoid_print
    print(
      'PERF epub=${(epubBytes / 1048576).toStringAsFixed(2)}MB '
      'fb2=${(fb2Bytes / 1048576).toStringAsFixed(2)}MB '
      'hash5mb=${hashMs}ms inspect30ch=${inspectMs}ms '
      'convertFb2=${convertMs}ms chapters=${result.chapterCount}',
    );

    // Sanity bounds only — the UI never waits on these because they run in
    // isolates, but a pathological regression should trip something.
    expect(hashMs, lessThan(30000));
    expect(inspectMs, lessThan(30000));
    expect(convertMs, lessThan(60000));
  });
}

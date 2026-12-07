import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Golden rasterization differs slightly across host platforms (FreeType
/// antialiasing on Linux vs Windows produces subpixel-level diffs even for
/// identical glyph outlines). The CI failure baseline measured 0.67% pixel
/// difference for text-heavy goldens, so 2% tolerance absorbs platform noise
/// while still catching real regressions: layout shifts, wrong colors or
/// missing widgets change far more than 2% of pixels in these fixed-surface
/// goldens.
const double _kGoldenTolerance = 0.02;

class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (!result.passed && result.diffPercent <= _kGoldenTolerance) {
      return true;
    }
    if (!result.passed) {
      // Surface the failure artifact the same way the default comparator does.
      await generateFailureOutput(result, golden, basedir);
    }
    return result.passed;
  }
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  if (goldenFileComparator is LocalFileComparator) {
    final base = (goldenFileComparator as LocalFileComparator).basedir;
    goldenFileComparator = _TolerantGoldenComparator(
      Uri.parse('$base/test.dart'),
    );
  }
  await testMain();
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Regression: a stray closing brace in the buildCSS template once glued
// itself into the `p, li, ...` selector, invalidating the whole rule and
// silently disabling line-height ("Плотно/Обычно/Свободно" did nothing).
// The check below scans the template, skipping ${...} interpolations, and
// requires the remaining CSS braces to balance exactly.
void main() {
  test('reader buildCSS template has balanced braces and line-height rule', () {
    final source =
        File('assets/reader/reader_bridge.js').readAsStringSync();
    const marker = 'const buildCSS = cfg => `';
    final start = source.indexOf(marker);
    expect(start, isNonNegative, reason: 'buildCSS template not found');

    var depth = 0;
    var i = start + marker.length;
    var sawLineHeight = false;
    final buffer = StringBuffer();
    while (i < source.length) {
      final ch = source[i];
      if (ch == '`') break; // end of the template literal
      if (ch == r'$' && i + 1 < source.length && source[i + 1] == '{') {
        // Skip the interpolation expression. Braces inside it (including
        // the nested dark-theme template) are balanced pairs, so plain
        // counting reaches its end correctly.
        var nest = 1;
        i += 2;
        while (i < source.length && nest > 0) {
          if (source[i] == '{') nest++;
          if (source[i] == '}') nest--;
          i++;
        }
        continue;
      }
      buffer.write(ch);
      if (ch == '{') depth++;
      if (ch == '}') {
        depth--;
        expect(
          depth,
          greaterThanOrEqualTo(0),
          reason: 'stray closing brace near: '
              '${buffer.toString().substring(buffer.length - 40 < 0 ? 0 : buffer.length - 40)}',
        );
      }
      i++;
    }

    final css = buffer.toString();
    expect(depth, 0, reason: 'unbalanced braces in buildCSS template');
    expect(css, contains('line-height:'));
    expect(css, contains('p, li, blockquote'));
  });
}

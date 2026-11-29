import 'dart:convert';

import 'package:charset/charset.dart';

String decodeXmlBytes(List<int> bytes) {
  final prefix = latin1.decode(bytes.take(256).toList(), allowInvalid: true);
  final match = RegExp(
    '''encoding=["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(prefix);
  final encodingName = match?.group(1) ?? 'utf-8';
  final encoding = Charset.getByName(encodingName, utf8) ?? utf8;
  return encoding.decode(bytes);
}

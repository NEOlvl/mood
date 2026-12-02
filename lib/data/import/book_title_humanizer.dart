import 'dart:convert';

import 'package:charset/charset.dart' as charset;
import 'package:path/path.dart' as p;

class HumanizedBookFileName {
  const HumanizedBookFileName({required this.title, required this.author});

  final String title;
  final String author;
}

/// Turns a machine-oriented file name into calm human-readable metadata.
///
/// The transform is intentionally conservative: it fixes separator and copy
/// noise produced by file managers, but does not flatten every word into a
/// mechanical title-case shape. In particular, mixed/lowercase names keep
/// their original interior letters. A single explicit `Author - Title`
/// delimiter (including the common `Author_-_Title` spelling) is also used
/// for TXT files where no better metadata exists.
HumanizedBookFileName humanizeBookFileName(String fileName) {
  var value = p.basename(fileName.trim());
  if (value.isEmpty) {
    return const HumanizedBookFileName(title: 'Книга', author: '');
  }

  final extension = p.extension(value).toLowerCase();
  if (const ['.epub', '.fb2', '.pdf', '.txt'].contains(extension)) {
    value = value.substring(0, value.length - extension.length);
  }

  value = _stripCopyArtifacts(value);
  value = _splitTrailingVolumeNumber(value);

  var author = '';
  final authorDelimiter = RegExp(r'[\s_]+-+[\s_]+');
  final delimiterMatches = authorDelimiter.allMatches(value).toList();
  if (delimiterMatches.length == 1) {
    final match = delimiterMatches.single;
    final possibleAuthor = value.substring(0, match.start);
    final possibleTitle = value.substring(match.end);
    final authorWords = possibleAuthor
        .split(RegExp(r'[\s_]+'))
        .where((part) => part.isNotEmpty)
        .length;
    if (possibleAuthor.trim().isNotEmpty &&
        possibleTitle.trim().isNotEmpty &&
        authorWords <= 5 &&
        RegExp(r'\p{L}', unicode: true).hasMatch(possibleAuthor)) {
      author = _humanizeSegment(possibleAuthor);
      value = possibleTitle;
    }
  }

  return HumanizedBookFileName(title: _humanizeSegment(value), author: author);
}

/// Turns a machine-oriented file name into a calm human-readable book title.
String humanizeBookFileTitle(String fileName) {
  return humanizeBookFileName(fileName).title;
}

String _stripCopyArtifacts(String input) {
  var value = input.trim();
  final copySuffix = RegExp(
    // Desktop and Android document providers most often produce "(1)". Keep
    // four-digit parenthesized years intact: those are often part of a title.
    r'(?:[\s_\-]*\(\s*\d{1,3}\s*\)|[\s_\-]+(?:copy|копия)(?:\s*\(?\d{1,3}\)?)?)\s*$',
    caseSensitive: false,
  );
  while (true) {
    final match = copySuffix.firstMatch(value);
    if (match == null || match.start == 0) {
      break;
    }
    value = value.substring(0, match.start).trimRight();
  }
  return value;
}

String _splitTrailingVolumeNumber(String value) {
  return value.replaceAllMapped(
    RegExp(
      r'(tom|том|vol|volume|chast|часть|kniga|книга)[\s_\-]*(\d{1,3})$',
      caseSensitive: false,
    ),
    (match) => '${match.group(1)} ${match.group(2)}',
  );
}

String _humanizeSegment(String input) {
  var value = input
      .replaceAll(RegExp(r'[_\-]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  value = value.replaceAll(RegExp(r'^[\s\-.]+|[\s\-.]+$'), '');
  if (value.isEmpty) {
    return 'Книга';
  }

  value = _transliterateConfidentRussian(value);
  return _conservativeSentenceCase(value);
}

/// Converts common Russian transliteration to Cyrillic only when nearly all
/// Latin tokens are recognizably transliterated Russian. The confidence gate
/// is deliberately strict so English titles such as "War and Peace" are not
/// rewritten into nonsense.
String _transliterateConfidentRussian(String value) {
  final tokens = value
      .split(RegExp(r'\s+'))
      .where((token) => token.isNotEmpty)
      .toList();
  final latinTokens = tokens
      .where((token) => RegExp(r'^[A-Za-z]+$').hasMatch(token))
      .toList();
  if (latinTokens.isEmpty) {
    return value;
  }
  // Mixed Cyrillic/Latin file names are usually intentional (for example a
  // Russian title plus an English series name). Do not rewrite those mixed
  // names; preserving them is safer than guessing.
  final hasCyrillic = tokens.any((token) => RegExp(r'[Ѐ-ӿ]').hasMatch(token));
  if (hasCyrillic) {
    return value;
  }

  const lexicon = {
    // Function words.
    'i', 'v', 'vo', 'na', 's', 'so', 'k', 'o', 'ob', 'ot', 'do', 'iz', 'po',
    'za', 'u', 'ne', 'no', 'da', 'ili', 'dlya', 'bez',
    // Frequent book-file and title words.
    'voyna', 'mir', 'tom', 'kniga', 'chast', 'roman', 'povest', 'rasskaz',
    'rasskazy', 'skazka', 'skazki', 'stihi', 'stihotvoreniya', 'lyubov',
    'smert', 'zhizn', 'dom', 'gorod', 'more', 'nebo', 'put', 'puti', 'den',
    'noch', 'vremya', 'god', 'goda', 'imya', 'syn', 'doch', 'otets', 'mat',
    'pervaya', 'pervy', 'vtoraya', 'vtoroy', 'tretya', 'tretiy', 'posledniy',
    'novy', 'novaya', 'bolshoy', 'malenkiy', 'russkiy', 'russkaya',
  };

  const functionWords = {
    'i',
    'v',
    'vo',
    'na',
    's',
    'so',
    'k',
    'o',
    'ob',
    'ot',
    'do',
    'iz',
    'po',
    'za',
    'u',
    'ne',
    'no',
    'da',
    'ili',
    'dlya',
    'bez',
  };
  final normalizedLatin = latinTokens
      .map((token) => token.toLowerCase())
      .toList();
  final hits = normalizedLatin.where(lexicon.contains).length;
  final lexicalHits = normalizedLatin
      .where(
        (token) => lexicon.contains(token) && !functionWords.contains(token),
      )
      .length;
  final hasStrongTransliterationShape = normalizedLatin.any(
    (token) =>
        RegExp(r'(zh|kh|ts|ch|sh|sch|ya|yu|yo|iy$|yy|xj|tj)').hasMatch(token),
  );
  final confident =
      lexicalHits >= 2 ||
      (lexicalHits >= 1 &&
          hasStrongTransliterationShape &&
          hits / latinTokens.length >= 0.5) ||
      (latinTokens.length <= 4 && hits == latinTokens.length && hits >= 2);
  if (!confident) {
    return value;
  }

  return tokens
      .map((token) {
        if (!RegExp(r'^[A-Za-z]+$').hasMatch(token)) {
          return token;
        }
        final transliterated = _inverseTransliterate(token.toLowerCase());
        final first = token[0];
        final startsUppercase =
            first.toUpperCase() == first && first.toLowerCase() != first;
        return startsUppercase
            ? _uppercaseFirst(transliterated)
            : transliterated;
      })
      .join(' ');
}

String _inverseTransliterate(String input) {
  const replacements = {
    'shch': 'щ',
    'sch': 'щ',
    'yo': 'ё',
    'zh': 'ж',
    'kh': 'х',
    'ts': 'ц',
    'ch': 'ч',
    'sh': 'ш',
    'ya': 'я',
    'ye': 'е',
    'yu': 'ю',
    'a': 'а',
    'b': 'б',
    'v': 'в',
    'g': 'г',
    'd': 'д',
    'e': 'е',
    'z': 'з',
    'i': 'и',
    'y': 'й',
    'k': 'к',
    'l': 'л',
    'm': 'м',
    'n': 'н',
    'o': 'о',
    'p': 'п',
    'r': 'р',
    's': 'с',
    't': 'т',
    'u': 'у',
    'f': 'ф',
    'h': 'х',
    'x': 'кс',
    'j': 'й',
    'q': 'к',
    'w': 'в',
  };
  final keys = replacements.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  final output = StringBuffer();
  var index = 0;
  while (index < input.length) {
    var matched = false;
    for (final key in keys) {
      if (input.startsWith(key, index)) {
        output.write(replacements[key]);
        index += key.length;
        matched = true;
        break;
      }
    }
    if (!matched) {
      output.write(input[index]);
      index++;
    }
  }
  return output.toString();
}

String _conservativeSentenceCase(String value) {
  final letters = value.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
  final hasUpper = letters.runes.any((rune) {
    final char = String.fromCharCode(rune);
    return char.toUpperCase() == char && char.toLowerCase() != char;
  });
  final hasLower = letters.runes.any((rune) {
    final char = String.fromCharCode(rune);
    return char.toLowerCase() == char && char.toUpperCase() != char;
  });

  if (letters.isNotEmpty && hasUpper && !hasLower) {
    // ALL-CAPS input carries no information about which interior words are
    // proper nouns. Instead of lowercasing everything (which damages names),
    // capitalize lexical words conservatively and lowercase only function
    // words. This keeps shouty file names readable while erring toward the
    // original capitalization when the correct casing is unknowable.
    const functionWords = {
      'и',
      'а',
      'в',
      'во',
      'на',
      'с',
      'со',
      'к',
      'о',
      'об',
      'от',
      'до',
      'из',
      'по',
      'за',
      'у',
      'не',
      'но',
      'да',
      'или',
      'для',
      'без',
      'and',
      'or',
      'of',
      'the',
      'a',
      'an',
      'in',
      'on',
      'at',
      'to',
      'for',
      'de',
      'la',
      'le',
      'von',
      'van',
    };
    final words = value.split(RegExp(r'\s+'));
    return words
        .asMap()
        .entries
        .map((entry) {
          final lower = entry.value.toLowerCase();
          if (entry.key > 0 && functionWords.contains(lower)) {
            return lower;
          }
          return _uppercaseFirst(lower);
        })
        .join(' ');
  }

  // Mixed-case input may already encode proper nouns. Preserve it exactly
  // except for making the first letter presentable.
  return _uppercaseFirst(value);
}

/// Returns true when an embedded metadata title looks like an actual title
/// rather than a placeholder/export artifact.
bool isMeaningfulEmbeddedTitle(String? value) {
  final normalized = cleanEmbeddedTitle(value ?? '');
  if (normalized.length < 3 || normalized.length > 180) {
    return false;
  }
  final letters = normalized.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
  if (letters.length < 2) {
    // Digits-only titles, scan counters, punctuation and one-letter export
    // placeholders are metadata noise rather than useful library names.
    return false;
  }
  if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(normalized)) {
    return false;
  }
  final lowered = normalized.toLowerCase();
  const placeholders = {
    'untitled',
    'untitled document',
    'document',
    'document1',
    'doc1',
    'new document',
    'blank document',
    'template',
    'unknown',
    'none',
    'no title',
    'final',
    'test',
    'без названия',
    'документ',
    'новый документ',
    'шаблон',
  };
  if (placeholders.contains(lowered)) {
    return false;
  }

  // Office-suite export filters very often copy the producing application or
  // source document into the PDF title, for example
  // "Microsoft Word - cv_final.docx".
  final officeMarker = RegExp(
    r'(microsoft\s+(office\s+)?word|ms\s*word|microsoft\s+(excel|powerpoint|office)|powerpoint\s+presentation|excel\s+workbook|openoffice|libreoffice|google\s+docs|wps\s+office|adobe\s+(indesign|framemaker|acrobat)|canva)',
  );
  if (officeMarker.hasMatch(lowered)) {
    return false;
  }

  if (RegExp(
    r'^(scan|document|doc|file|image|book)[\s_\-]*\d+$',
    caseSensitive: false,
  ).hasMatch(normalized)) {
    return false;
  }
  if (RegExp(
    r'(^[a-z]:[\\/]|[\\/]users[\\/]|\.(pdf|docx?|odt|rtf|txt|epub|fb2|xlsx?|pptx?)\b)',
    caseSensitive: false,
  ).hasMatch(normalized)) {
    return false;
  }
  if (normalized.contains('�') || normalized.contains('â€')) {
    return false;
  }
  final mojibakeMarkers = RegExp('[ÃÂÐÑðÿâ�]').allMatches(normalized).length;
  if (mojibakeMarkers >= 3) {
    return false;
  }
  final lettersAndDigits = normalized
      .replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '')
      .length;
  if (lettersAndDigits / normalized.runes.length < 0.35) {
    return false;
  }
  return true;
}

/// Normalizes whitespace/control characters in embedded metadata, repairs
/// common Windows-1251/UTF-8 mojibake, and removes copied document extensions.
String cleanEmbeddedTitle(String value) {
  var normalized = value
      .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  normalized = repairMojibake(normalized);
  normalized = normalized
      .replaceAll(RegExp(r"""^["'“”]+|["'“”]+$"""), '')
      .trim();

  var strippedDocumentExtension = false;
  while (true) {
    final match = RegExp(
      r'\.(pdf|docx?|odt|rtf|txt|epub|fb2|xlsx?|pptx?)$',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (match == null) {
      break;
    }
    normalized = normalized.substring(0, match.start).trimRight();
    strippedDocumentExtension = true;
  }
  if (strippedDocumentExtension &&
      RegExp(r'[_]{1,}|[-]{2,}').hasMatch(normalized)) {
    normalized = _humanizeSegment(normalized);
  }
  return normalized
      .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Repairs the two mojibake forms most often found in exported PDF metadata:
/// UTF-8 bytes interpreted as Windows-1252, and Windows-1251 Cyrillic bytes
/// interpreted as Windows-1252. The repair is score-based and is not applied
/// to clean text, so legitimate accented Latin titles remain unchanged.
String repairMojibake(String input) {
  final suspiciousMarkers = RegExp('[ÃÂÐÑðÿâ�]').allMatches(input).length;
  if (suspiciousMarkers == 0) {
    return input;
  }
  List<int> bytes;
  try {
    bytes = charset.windows1252.encode(input);
  } catch (_) {
    return input;
  }

  final inputScore = _metadataTextScore(input);
  try {
    final utf8Candidate = utf8.decode(bytes);
    // Byte-for-byte valid UTF-8 is much stronger evidence than the merely
    // Cyrillic-looking noise produced when the same bytes are decoded as
    // cp1251. Prefer it even though the cp1251 candidate can otherwise win a
    // naive script-count score.
    if (_metadataTextScore(utf8Candidate) > inputScore) {
      return utf8Candidate;
    }
  } catch (_) {
    // Not UTF-8-as-cp1252 mojibake.
  }

  final cp1251Candidate = charset.windows1251.decode(bytes, allowInvalid: true);
  return _metadataTextScore(cp1251Candidate) > inputScore
      ? cp1251Candidate
      : input;
}

double _metadataTextScore(String value) {
  var score = 0.0;
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    if (RegExp(r'[Ѐ-ӿ]').hasMatch(char)) {
      score += 4;
    } else if (RegExp(r'\p{L}', unicode: true).hasMatch(char)) {
      score += 1;
    } else if (char == ' ') {
      score += 0.5;
    }
    if (RegExp('[ÃÂÐÑðÿâ�]').hasMatch(char)) {
      score -= 12;
    }
    if (rune < 0x20 || rune == 0x7f) {
      score -= 20;
    }
  }
  return score;
}

String _uppercaseFirst(String value) {
  if (value.isEmpty) {
    return value;
  }
  final first = String.fromCharCode(value.runes.first);
  final rest = value.substring(first.length);
  return '${first.toUpperCase()}$rest';
}

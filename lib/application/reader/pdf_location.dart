/// Codec for PDF bookmark/progress location strings.
///
/// Pages are 1-based, matching the user-facing «Стр. N» numbering.
///
/// Formats:
/// - page bookmark / progress: `pdf:<page>` (e.g. `pdf:12`)
/// - fragment bookmark: `pdf:<page>;<rects>` where rects is a `|`-separated
///   list of `x,y,width,height` rectangles normalized to 0..1 page
///   coordinates with 4 decimal digits (e.g. `pdf:12;0.1000,0.2500,0.8000,0.0300`).
class PdfLocation {
  const PdfLocation({required this.page, this.rects = const []});

  final int page;
  final List<PdfNormRect> rects;

  bool get isFragment => rects.isNotEmpty;

  String format() {
    final base = 'pdf:$page';
    if (rects.isEmpty) {
      return base;
    }
    return '$base;${rects.map((rect) => rect.format()).join('|')}';
  }

  static PdfLocation? parse(String location) {
    if (!location.startsWith('pdf:')) {
      return null;
    }
    final rest = location.substring(4);
    final semicolon = rest.indexOf(';');
    final pagePart = semicolon < 0 ? rest : rest.substring(0, semicolon);
    final page = int.tryParse(pagePart);
    if (page == null || page < 1) {
      return null;
    }
    if (semicolon < 0) {
      return PdfLocation(page: page);
    }
    final rectsPart = rest.substring(semicolon + 1);
    if (rectsPart.isEmpty) {
      return PdfLocation(page: page);
    }
    final rects = <PdfNormRect>[];
    for (final chunk in rectsPart.split('|')) {
      final rect = PdfNormRect.parse(chunk);
      if (rect == null) {
        return null;
      }
      rects.add(rect);
    }
    if (rects.isEmpty) {
      return null;
    }
    return PdfLocation(page: page, rects: rects);
  }

  static bool isPdfLocation(String location) => location.startsWith('pdf:');
}

class PdfNormRect {
  const PdfNormRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  final double x;
  final double y;
  final double width;
  final double height;

  String format() {
    return '${_fmt(x)},${_fmt(y)},${_fmt(width)},${_fmt(height)}';
  }

  static String _fmt(double value) => value.toStringAsFixed(4);

  static PdfNormRect? parse(String chunk) {
    final parts = chunk.split(',');
    if (parts.length != 4) {
      return null;
    }
    final values = parts.map(double.tryParse).toList();
    if (values.any((value) => value == null)) {
      return null;
    }
    final x = values[0]!;
    final y = values[1]!;
    final width = values[2]!;
    final height = values[3]!;
    if (width <= 0 || height <= 0) {
      return null;
    }
    if (x < 0 || y < 0 || x > 1 || y > 1 || width > 1 || height > 1) {
      return null;
    }
    return PdfNormRect(x: x, y: y, width: width, height: height);
  }
}

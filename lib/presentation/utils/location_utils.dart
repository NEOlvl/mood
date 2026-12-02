int? locationPageNumber(String location) {
  if (location.startsWith('pdf:')) {
    final rest = location.substring(4);
    final semicolon = rest.indexOf(';');
    return int.tryParse(semicolon < 0 ? rest : rest.substring(0, semicolon));
  }
  const prefix = 'demo-page-';
  if (location.startsWith(prefix)) {
    return int.tryParse(location.substring(prefix.length));
  }
  return int.tryParse(location);
}

/// Returns an explicit page number when the location encodes one. EPUB CFIs
/// do not contain pagination, so fall back to the deterministic position in
/// the book's location range represented by the saved reading fraction.
int? readingProgressPageNumber({
  required String location,
  required double percent,
  required int totalLocations,
}) {
  final explicit = locationPageNumber(location);
  if (explicit != null) {
    return explicit;
  }
  if (totalLocations <= 0) {
    return null;
  }
  return (percent.clamp(0.0, 1.0) * totalLocations)
      .round()
      .clamp(1, totalLocations)
      .toInt();
}

String formatPercent(double value) {
  return '${(value.clamp(0.0, 1.0) * 100).round()}%';
}

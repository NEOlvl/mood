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

String formatPercent(double value) {
  return '${(value.clamp(0.0, 1.0) * 100).round()}%';
}

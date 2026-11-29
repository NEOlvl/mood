int? locationPageNumber(String location) {
  const prefix = 'demo-page-';
  if (location.startsWith(prefix)) {
    return int.tryParse(location.substring(prefix.length));
  }
  return int.tryParse(location);
}

String formatPercent(double value) {
  return '${(value.clamp(0.0, 1.0) * 100).round()}%';
}

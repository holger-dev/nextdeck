/// Bereitet eine Kartenbeschreibung für die kompakte Kachel-Vorschau auf
/// (Board- und Anstehend-Karten): `<details>`-Blöcke werden komplett
/// ausgeklammert — sie sind zugeklappter Zusatzinhalt und würden in der
/// Vorschau nur als rohes Markup erscheinen. Verschachtelte Blöcke werden
/// von innen nach außen aufgelöst, unvollständiges Markup (fehlendes
/// `</details>`) wird ab dem öffnenden Tag gekappt, einzelne Rest-Tags
/// werden entfernt. Liefert null, wenn danach nichts Anzeigbares übrig
/// bleibt — die Kachel zeigt dann keine Text-Vorschau (das
/// Beschreibungs-Icon in der Meta-Zeile bleibt davon unberührt).
String? descriptionPreview(String? description) {
  if (description == null || description.trim().isEmpty) return null;
  // Kacheln werden beim Scrollen ständig neu gebaut, der Text ändert sich
  // selten → Ergebnis merken.
  if (_cache.length > 500) _cache.clear();
  return _cache.putIfAbsent(description, () => _buildPreview(description));
}

final Map<String, String?> _cache = {};

String? _buildPreview(String raw) {
  var s = raw;
  // Innerste Blöcke iterativ entfernen — löst Verschachtelung auf.
  final block = RegExp(r'<details\b[^>]*>(?:(?!<details\b).)*?</details\s*>',
      caseSensitive: false, dotAll: true);
  String prev;
  do {
    prev = s;
    s = s.replaceAll(block, '');
  } while (s != prev);
  // Unvollständiger Block ohne schließendes Tag: ab <details bis Ende weg.
  s = s.replaceFirst(
      RegExp(r'<details\b[^>]*>.*$', caseSensitive: false, dotAll: true), '');
  // Einzelne stehen gebliebene Tags.
  s = s.replaceAll(
      RegExp(r'</?(details|summary)\b[^>]*>', caseSensitive: false), '');
  s = s.trim();
  return s.isEmpty ? null : s;
}

final Map<String, String> _previewLineCache = {};

/// Macht aus Markdown eine lesbare Zeile für Kacheln („☐ eins ☑ zwei").
String markdownPreviewLine(String src) {
  if (src.isEmpty) return src;
  if (_previewLineCache.length > 500) _previewLineCache.clear();
  return _previewLineCache.putIfAbsent(src, () => _buildPreviewLine(src));
}

String _buildPreviewLine(String src) {
  var s = src.trim();
  // Convert task list items
  s = s.replaceAllMapped(RegExp(r"^\s*- \[( |x|X)\]\s*", multiLine: true),
      (m) => m[1]!.trim().toLowerCase() == 'x' ? '☑ ' : '☐ ');
  // Remove code spans
  s = s.replaceAllMapped(RegExp(r"`([^`]*)`"), (m) => m.group(1) ?? '');
  // Strip emphasis/bold/strike
  s = s.replaceAllMapped(RegExp(r"\*\*([^*]+)\*\*"), (m) => m.group(1) ?? '');
  s = s.replaceAllMapped(RegExp(r"\*([^*]+)\*"), (m) => m.group(1) ?? '');
  s = s.replaceAllMapped(RegExp(r"~~([^~]+)~~"), (m) => m.group(1) ?? '');
  // Convert links [text](url) -> text
  s = s.replaceAllMapped(
      RegExp(r"\[([^\]]+)\]\(([^)]+)\)"), (m) => m.group(1) ?? '');
  // Strip headings and blockquotes markers
  s = s.replaceAll(RegExp(r"^\s*#+\s*", multiLine: true), '');
  s = s.replaceAll(RegExp(r"^\s*>+\s*", multiLine: true), '');
  // Replace bullets with middle dot
  s = s.replaceAll(RegExp(r"^\s*[-*+]\s+", multiLine: true), '• ');
  // Collapse whitespace/newlines into single line for tile
  s = s.replaceAll(RegExp(r"\s+"), ' ').trim();
  return s;
}

/// A bare Drive file id. Real ids are far longer than the minimum, which only
/// keeps a stray word from passing for one.
final RegExp _bareId = RegExp(r'^[A-Za-z0-9_-]{15,}$');

/// A Drive or Docs link somewhere in a pasted text, with or without scheme.
final RegExp _driveLink = RegExp(
  r'(?<![\w./-])(?:https?://)?(?:drive|docs)\.google\.com/[^\s<>"]+',
  caseSensitive: false,
);

/// The Drive file id in [input], or `null` when there is none.
///
/// [input] is what an invited member pastes (ADR-11, D6 "Unirsi"): the
/// invitation code (the id itself), a link to the file, or a message that
/// contains such a link. Folder links are not a pantry and yield `null`.
String? extractDriveFileId(String input) {
  final text = input.trim();
  if (_bareId.hasMatch(text)) {
    return text;
  }
  final link = _driveLink.firstMatch(text)?.group(0);
  if (link == null) {
    return null;
  }
  final uri = Uri.tryParse(link.contains('://') ? link : 'https://$link');
  if (uri == null) {
    return null;
  }
  final segments = uri.pathSegments;
  if (segments.contains('folders')) {
    return null;
  }
  // `…/file/d/<id>/view`, `…/document/d/<id>/edit`, or `…?id=<id>`.
  final marker = segments.indexOf('d');
  final candidate = marker >= 0 && marker + 1 < segments.length
      ? segments[marker + 1]
      : uri.queryParameters['id'];
  return candidate != null && _bareId.hasMatch(candidate) ? candidate : null;
}

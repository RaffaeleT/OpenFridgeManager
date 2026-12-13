/// A backup snapshot stored in the user-chosen backup folder.
///
/// Deliberately free of any SAF-specific type: this is what the Settings UI
/// renders and what the tests assert on, so it must not drag the storage
/// client into either.
class BackupSnapshot {
  /// Creates a snapshot descriptor.
  const BackupSnapshot({
    required this.uri,
    required this.name,
    required this.createdAt,
    required this.sizeBytes,
    this.schemaVersion,
    this.deviceId,
  });

  /// The handle used to download or delete this snapshot: the SAF document
  /// URI, or the Drive file id (ADR-11, D1). Opaque outside the client that
  /// produced it.
  final String uri;

  /// The document name, as produced by [BackupSnapshotNaming.buildFileName].
  final String name;

  /// When the snapshot was created, according to the *file name*.
  ///
  /// Parsed from the name rather than read from Drive's `createdTime` so that
  /// ordering stays consistent with what the user sees, and so that a snapshot
  /// copied between accounts keeps its original identity.
  final DateTime createdAt;

  /// Size of the uploaded database file in bytes.
  final int sizeBytes;

  /// Schema version the snapshot was written with, parsed from the file name.
  ///
  /// `null` when the name does not follow the expected convention. Used only
  /// to *warn* early in the UI; the authoritative check happens on the
  /// downloaded bytes (see `SnapshotValidator`), because a file name is
  /// user-modifiable metadata and must never be trusted to gate a restore.
  final int? schemaVersion;

  /// Id of the device that produced the snapshot, parsed from the file name.
  ///
  /// Lets the user tell "the backup from my tablet" from "the backup from my
  /// phone" in the restore picker, which is the only defence the snapshot
  /// model offers against restoring the wrong device's data (see ADR-04).
  final String? deviceId;

  @override
  String toString() => 'BackupSnapshot($name, ${sizeBytes}B)';
}

/// Encodes and decodes the snapshot file name.
///
/// # Why the metadata lives in the name
///
/// SAF document providers vary in whether and how they expose custom file
/// properties, but every one of them keeps a name, and the name travels with
/// the file even if it is copied or re-uploaded by some other means. Since
/// the restore picker must show *something* even for a snapshot this app
/// version does not fully understand, the name is the more robust carrier.
///
/// The format is:
///
/// ```text
/// ofm-<utc-iso-basic>-v<schemaVersion>-<deviceId>.sqlite
/// ofm-20260813T091500Z-v1-3f2a9c1b.sqlite
/// ```
///
/// The timestamp is UTC in basic ISO-8601 form, zero padded and fixed width,
/// so a plain lexicographic sort over names is also a chronological sort — no
/// date parsing is needed to find the newest or the oldest snapshot, which is
/// what makes retention cheap and, more importantly, deterministic across
/// devices in different timezones.
abstract final class BackupSnapshotNaming {
  /// Prefix identifying a snapshot produced by this app.
  static const String prefix = 'ofm-';

  /// Extension used for snapshot files.
  static const String extension = '.sqlite';

  /// Number of leading characters of the device id kept in the file name.
  ///
  /// The full device id is a UUID; 8 characters are enough to tell a handful
  /// of the user's own devices apart, and keep the name short enough to stay
  /// readable in the restore picker.
  static const int deviceIdLength = 8;

  /// Builds the snapshot file name for [createdAt], [schemaVersion] and
  /// [deviceId].
  ///
  /// [createdAt] is normalized to UTC: two devices in different timezones must
  /// produce names that sort against each other correctly, which local time
  /// cannot guarantee.
  static String buildFileName({
    required DateTime createdAt,
    required int schemaVersion,
    required String deviceId,
  }) {
    final utc = createdAt.toUtc();
    final stamp =
        '${_pad(utc.year, 4)}${_pad(utc.month, 2)}${_pad(utc.day, 2)}'
        'T${_pad(utc.hour, 2)}${_pad(utc.minute, 2)}${_pad(utc.second, 2)}Z';
    final shortDevice = _sanitizeDeviceId(deviceId);
    return '$prefix$stamp-v$schemaVersion-$shortDevice$extension';
  }

  /// Parses [fileName], returning `null` when it is not a snapshot name this
  /// app produced.
  ///
  /// Returning `null` rather than throwing is deliberate: the backup folder is
  /// chosen by the user and may contain anything else they keep there, and an
  /// unrecognized file must be skipped by retention, not crash it. Deleting
  /// what we cannot parse would be the dangerous behaviour.
  ///
  /// # Accepts only what [buildFileName] can emit
  ///
  /// The acceptance test is not "does this look roughly like a snapshot name"
  /// but "could this app have written it": every field is validated against the
  /// exact shape [buildFileName] produces, including the device id, which
  /// [_sanitizeDeviceId] restricts to 1–[deviceIdLength] alphanumeric
  /// characters.
  ///
  /// That last check is the one that matters, and it is not hypothetical. A
  /// looser parser that accepted any trailing text would accept
  /// `ofm-20260801T000000Z-v2-deviceab (copy).sqlite` — the name a file manager
  /// gives a duplicate, and the most likely foreign file in a real backup
  /// folder, since making such a copy is exactly what a user does to keep a
  /// snapshot safe from rotation. Recognizing it would hand it to retention as
  /// a deletion candidate and destroy the user's deliberate safeguard. A name
  /// this app cannot have written is, by definition, not this app's to delete.
  static ParsedSnapshotName? parse(String fileName) {
    if (!fileName.startsWith(prefix) || !fileName.endsWith(extension)) {
      return null;
    }
    final body = fileName.substring(
      prefix.length,
      fileName.length - extension.length,
    );
    final parts = body.split('-');
    if (parts.length != 3) {
      return null;
    }
    final createdAt = _parseStamp(parts[0]);
    if (createdAt == null) {
      return null;
    }
    final versionPart = parts[1];
    if (!versionPart.startsWith('v')) {
      return null;
    }
    final schemaVersion = int.tryParse(versionPart.substring(1));
    if (schemaVersion == null || schemaVersion < 1) {
      return null;
    }
    // The device id must be exactly what `_sanitizeDeviceId` can emit:
    // alphanumeric, non-empty, no longer than `deviceIdLength`. Anything else —
    // a space, a parenthesis, a trailing suffix — means some other tool named
    // this file, so it is not ours to prune. See the doc above.
    final deviceId = parts[2];
    if (!_isSanitizedDeviceId(deviceId)) {
      return null;
    }
    return ParsedSnapshotName(
      createdAt: createdAt,
      schemaVersion: schemaVersion,
      deviceId: deviceId,
    );
  }

  /// Whether [value] is a device id [_sanitizeDeviceId] could have produced.
  static bool _isSanitizedDeviceId(String value) {
    if (value.isEmpty || value.length > deviceIdLength) {
      return false;
    }
    return _alphanumeric.matchAsPrefix(value)?.end == value.length;
  }

  static final RegExp _alphanumeric = RegExp(r'[A-Za-z0-9]+');

  static String _sanitizeDeviceId(String deviceId) {
    // '-' is the field separator and would break parsing; UUIDs contain them.
    final compact = deviceId.replaceAll(RegExp('[^A-Za-z0-9]'), '');
    if (compact.isEmpty) {
      return 'unknown';
    }
    return compact.length <= deviceIdLength
        ? compact
        : compact.substring(0, deviceIdLength);
  }

  /// Parses the fixed-width `yyyyMMddTHHmmssZ` stamp, or returns `null`.
  ///
  /// Strict for the same reason [parse] is: the stamp is one of the fields that
  /// decides whether a file is this app's to delete.
  ///
  /// Two traps are closed explicitly. `int.tryParse` accepts signs and
  /// surrounding whitespace, so `'+1'` and `' 1'` would pass a digits-only field
  /// — hence [_parseFixedDigits]. And `DateTime.utc` *normalizes* out-of-range
  /// components instead of rejecting them, turning month 99 into a date three
  /// years later rather than an error, so the parsed instant is round-tripped
  /// back through its own components and rejected unless it reproduces the input
  /// exactly.
  static DateTime? _parseStamp(String stamp) {
    // yyyyMMddTHHmmssZ
    if (stamp.length != 16 || stamp[8] != 'T' || stamp[15] != 'Z') {
      return null;
    }
    final year = _parseFixedDigits(stamp, 0, 4);
    final month = _parseFixedDigits(stamp, 4, 6);
    final day = _parseFixedDigits(stamp, 6, 8);
    final hour = _parseFixedDigits(stamp, 9, 11);
    final minute = _parseFixedDigits(stamp, 11, 13);
    final second = _parseFixedDigits(stamp, 13, 15);
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null ||
        second == null) {
      return null;
    }
    final parsed = DateTime.utc(year, month, day, hour, minute, second);
    // Reject anything `DateTime.utc` had to normalize: 2026-99-99 must not be
    // silently accepted as a valid snapshot stamp.
    if (parsed.year != year ||
        parsed.month != month ||
        parsed.day != day ||
        parsed.hour != hour ||
        parsed.minute != minute ||
        parsed.second != second) {
      return null;
    }
    return parsed;
  }

  /// Parses `[start, end)` of [source] as digits only, rejecting signs and
  /// whitespace that `int.tryParse` would otherwise accept.
  static int? _parseFixedDigits(String source, int start, int end) {
    for (var i = start; i < end; i++) {
      final code = source.codeUnitAt(i);
      if (code < 0x30 || code > 0x39) {
        return null;
      }
    }
    return int.parse(source.substring(start, end));
  }

  static String _pad(int value, int width) =>
      value.toString().padLeft(width, '0');
}

/// The metadata encoded in a snapshot file name.
class ParsedSnapshotName {
  /// Creates a parsed file name.
  const ParsedSnapshotName({
    required this.createdAt,
    required this.schemaVersion,
    required this.deviceId,
  });

  /// Creation instant, in UTC.
  final DateTime createdAt;

  /// Schema version declared by the name.
  final int schemaVersion;

  /// Truncated device id declared by the name.
  final String deviceId;
}

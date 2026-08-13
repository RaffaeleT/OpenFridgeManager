/// A backup snapshot stored in the Drive `appDataFolder`.
///
/// Deliberately free of any `googleapis` type: this is what the Settings UI
/// renders and what the tests assert on, so it must not drag the Drive client
/// into either.
class DriveSnapshot {
  /// Creates a snapshot descriptor.
  const DriveSnapshot({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.sizeBytes,
    this.schemaVersion,
    this.deviceId,
  });

  /// The Drive file id, used to download or delete this snapshot.
  final String id;

  /// The Drive file name, as produced by [DriveSnapshotNaming.buildFileName].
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
  String toString() => 'DriveSnapshot($name, ${sizeBytes}B)';
}

/// Encodes and decodes the snapshot file name.
///
/// # Why the metadata lives in the name
///
/// Drive supports custom file properties, but reading them requires an extra
/// field selection on every list call and they are lost the moment a file is
/// copied or re-uploaded by any other means. The file name travels with the
/// file. Since the restore picker must show *something* even for a snapshot
/// this app version does not fully understand, the name is the more robust
/// carrier.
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
abstract final class DriveSnapshotNaming {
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
  /// Returning `null` rather than throwing is deliberate: `appDataFolder` is
  /// shared with anything else this app might store there in the future, and
  /// an unrecognized file must be skipped by retention, not crash it. Deleting
  /// what we cannot parse would be the dangerous behaviour.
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
    if (schemaVersion == null) {
      return null;
    }
    return ParsedSnapshotName(
      createdAt: createdAt,
      schemaVersion: schemaVersion,
      deviceId: parts[2],
    );
  }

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

  static DateTime? _parseStamp(String stamp) {
    // yyyyMMddTHHmmssZ
    if (stamp.length != 16 || stamp[8] != 'T' || stamp[15] != 'Z') {
      return null;
    }
    final year = int.tryParse(stamp.substring(0, 4));
    final month = int.tryParse(stamp.substring(4, 6));
    final day = int.tryParse(stamp.substring(6, 8));
    final hour = int.tryParse(stamp.substring(9, 11));
    final minute = int.tryParse(stamp.substring(11, 13));
    final second = int.tryParse(stamp.substring(13, 15));
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null ||
        second == null) {
      return null;
    }
    return DateTime.utc(year, month, day, hour, minute, second);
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

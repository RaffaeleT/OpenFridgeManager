/// The shared pantry file: model, encoding and validation (ADR-11, D3).
///
/// ```json
/// {"format": "ofm-pantry", "payloadVersion": 1, "pantryId": "<uuid>",
///  "writtenBy": "<device_id>", "writtenAt": 1765584000,
///  "rows": {"locations": [], "categories": [], "status_rules": [],
///           "product_items": [{"id": "…", "…": "…", "updated_at": 1765583990,
///             "deleted_at": null, "sync_version": 3,
///             "source_device_id": "…"}]}}
/// ```
///
/// # Strict on purpose
///
/// A file that fails validation is never applied and never overwritten
/// (D3 step 4): a cycle that met it stops without writing anything, locally
/// or remotely. Hence the strictness: at a given `payloadVersion` every row
/// must have exactly the columns of its table (or exactly the stub columns),
/// with the right types, nullability and lengths. A row that passed is safe
/// to write with raw SQL, which bypasses drift's own Dart-side checks.
///
/// # `payloadVersion`
///
/// Distinct from the database `kSchemaVersion`: it grows only when the set of
/// synced columns changes. A device **does not apply and does not write** a
/// file whose `payloadVersion` is greater than its own
/// ([PantryPayloadProblem.tooNew]): it would drop the columns it does not
/// know when rewriting the file, the same reason `SnapshotValidator` refuses
/// a snapshot of a newer schema. A device with a newer version brings the
/// file to its version by writing it; with version 1 there is nothing older
/// to upgrade yet.
library;

import 'dart:convert';

import 'sync_schema.dart';

/// Value of the `format` field.
const String kPantryFormat = 'ofm-pantry';

/// The `payloadVersion` this build reads and writes.
const int kPantryPayloadVersion = 1;

/// A decoded, validated pantry file.
class PantryPayload {
  /// Creates a payload. [rows] holds, for every table in [syncTables], its
  /// rows: full rows with exactly the payload columns, or stubs.
  const PantryPayload({
    required this.pantryId,
    required this.writtenBy,
    required this.writtenAt,
    required this.rows,
    this.payloadVersion = kPantryPayloadVersion,
  });

  /// Identity of the pantry, fixed at creation.
  final String pantryId;

  /// `device_id` of the device that wrote this version. Diagnostic.
  final String writtenBy;

  /// Wall clock of the writer, unix seconds. Diagnostic.
  final int writtenAt;

  /// The file's `payloadVersion`.
  final int payloadVersion;

  /// Rows per table name.
  final Map<String, List<SyncRow>> rows;

  /// Rows of [table] keyed by id.
  Map<String, SyncRow> rowsById(String table) => {
    for (final row in rows[table] ?? const <SyncRow>[])
      row['id']! as String: row,
  };
}

/// Why a pantry file was refused.
enum PantryPayloadProblem {
  /// Not JSON, or not a JSON object.
  notJson,

  /// `format` is not [kPantryFormat].
  wrongFormat,

  /// `payloadVersion` greater than [kPantryPayloadVersion]: sync pauses until
  /// the app is updated.
  tooNew,

  /// The file declares another pantry than the one this device belongs to.
  wrongPantry,

  /// Header or rows do not have the expected shape.
  malformed,
}

/// A refused pantry file.
class PantryPayloadException implements Exception {
  /// Creates a refusal for [problem].
  const PantryPayloadException(this.problem, this.message);

  /// Why the file was refused.
  final PantryPayloadProblem problem;

  /// Diagnostic detail.
  final String message;

  @override
  String toString() => 'PantryPayloadException(${problem.name}): $message';
}

/// Encodes and decodes [PantryPayload]s.
abstract final class PantryPayloadCodec {
  static const Set<String> _headerKeys = {
    'format',
    'payloadVersion',
    'pantryId',
    'writtenBy',
    'writtenAt',
    'rows',
  };

  /// Encodes [payload] as the file content.
  static String encode(PantryPayload payload) {
    return jsonEncode(<String, Object?>{
      'format': kPantryFormat,
      'payloadVersion': payload.payloadVersion,
      'pantryId': payload.pantryId,
      'writtenBy': payload.writtenBy,
      'writtenAt': payload.writtenAt,
      'rows': <String, Object?>{
        for (final spec in syncTables)
          spec.name: payload.rows[spec.name] ?? const <SyncRow>[],
      },
    });
  }

  /// Decodes and validates [content].
  ///
  /// With [expectedPantryId], a file of another pantry is refused with
  /// [PantryPayloadProblem.wrongPantry]. Throws [PantryPayloadException];
  /// never returns a partially valid payload.
  static PantryPayload decode(String content, {String? expectedPantryId}) {
    final Object? json;
    try {
      json = jsonDecode(content);
    } on FormatException catch (e) {
      throw PantryPayloadException(PantryPayloadProblem.notJson, e.message);
    }
    if (json is! Map<String, Object?>) {
      throw const PantryPayloadException(
        PantryPayloadProblem.notJson,
        'the file is not a JSON object',
      );
    }
    if (json['format'] != kPantryFormat) {
      throw PantryPayloadException(
        PantryPayloadProblem.wrongFormat,
        'format is ${json['format']}',
      );
    }
    // The version first: a newer file may legitimately have another shape,
    // and must be reported as "update the app", not as malformed.
    final version = json['payloadVersion'];
    if (version is! int || version < 1) {
      throw PantryPayloadException(
        PantryPayloadProblem.malformed,
        'payloadVersion is $version',
      );
    }
    if (version > kPantryPayloadVersion) {
      throw PantryPayloadException(
        PantryPayloadProblem.tooNew,
        'payloadVersion $version > $kPantryPayloadVersion',
      );
    }
    if (!_sameKeys(json.keys, _headerKeys)) {
      throw PantryPayloadException(
        PantryPayloadProblem.malformed,
        'unexpected header keys ${json.keys.toList()}',
      );
    }
    final pantryId = _nonEmptyString(json['pantryId'], 'pantryId');
    if (expectedPantryId != null && pantryId != expectedPantryId) {
      throw PantryPayloadException(
        PantryPayloadProblem.wrongPantry,
        'pantryId $pantryId, expected $expectedPantryId',
      );
    }
    final writtenBy = _nonEmptyString(json['writtenBy'], 'writtenBy');
    final writtenAt = json['writtenAt'];
    if (writtenAt is! int) {
      throw const PantryPayloadException(
        PantryPayloadProblem.malformed,
        'writtenAt is not an integer',
      );
    }
    final rows = json['rows'];
    if (rows is! Map<String, Object?> ||
        !_sameKeys(rows.keys, {for (final spec in syncTables) spec.name})) {
      throw const PantryPayloadException(
        PantryPayloadProblem.malformed,
        'rows must list exactly the synced tables',
      );
    }
    return PantryPayload(
      pantryId: pantryId,
      writtenBy: writtenBy,
      writtenAt: writtenAt,
      payloadVersion: version,
      rows: {
        for (final spec in syncTables)
          spec.name: _decodeTable(spec, rows[spec.name]),
      },
    );
  }

  static List<SyncRow> _decodeTable(SyncTableSpec spec, Object? value) {
    if (value is! List<Object?>) {
      throw PantryPayloadException(
        PantryPayloadProblem.malformed,
        '${spec.name} is not a list',
      );
    }
    final fullKeys = spec.payloadColumnNames.toSet();
    final stubKeys = stubColumnNames.toSet();
    final ids = <String>{};
    final statusKeys = <String>{};
    final decoded = <SyncRow>[];
    for (final raw in value) {
      if (raw is! Map<String, Object?>) {
        throw PantryPayloadException(
          PantryPayloadProblem.malformed,
          '${spec.name}: a row is not an object',
        );
      }
      final isStubShape = _sameKeys(raw.keys, stubKeys);
      if (!isStubShape && !_sameKeys(raw.keys, fullKeys)) {
        throw PantryPayloadException(
          PantryPayloadProblem.malformed,
          '${spec.name}: unexpected columns ${raw.keys.toList()}',
        );
      }
      final row = <String, Object?>{};
      for (final column in spec.payloadColumns) {
        if (!raw.containsKey(column.name)) {
          continue; // a stub: payload columns absent by definition
        }
        row[column.name] = _checkValue(spec, column, raw[column.name]);
      }
      final id = row['id']! as String;
      if (!ids.add(id)) {
        throw PantryPayloadException(
          PantryPayloadProblem.malformed,
          '${spec.name}: duplicate id $id',
        );
      }
      if (isStubShape && row['deleted_at'] == null) {
        throw PantryPayloadException(
          PantryPayloadProblem.malformed,
          '${spec.name}: stub $id is not a tombstone',
        );
      }
      // `status_rules.status_key` is UNIQUE in the database: a file breaking
      // it would abort the apply transaction, so it is refused up front with
      // a precise reason instead.
      if (spec.name == statusRulesSpec.name && !isStubShape) {
        final key = row['status_key']! as String;
        if (!statusKeys.add(key)) {
          throw PantryPayloadException(
            PantryPayloadProblem.malformed,
            'status_rules: duplicate status_key $key',
          );
        }
      }
      decoded.add(row);
    }
    return decoded;
  }

  static Object? _checkValue(
    SyncTableSpec spec,
    SyncColumnSpec column,
    Object? value,
  ) {
    PantryPayloadException bad(String why) => PantryPayloadException(
      PantryPayloadProblem.malformed,
      '${spec.name}.${column.name}: $why',
    );
    if (value == null) {
      if (!column.nullable) {
        throw bad('null in a NOT NULL column');
      }
      return null;
    }
    switch (column.type) {
      case SyncColumnType.text:
        if (value is! String) {
          throw bad('not a string');
        }
        final min = column.minLength;
        final max = column.maxLength;
        if ((min != null && value.length < min) ||
            (max != null && value.length > max)) {
          throw bad('length ${value.length} out of bounds');
        }
        return value;
      case SyncColumnType.integer:
      case SyncColumnType.dateTime:
        if (value is! int) {
          throw bad('not an integer');
        }
        return value;
      case SyncColumnType.boolean:
        // `is int` first: `1.0 == 1` in Dart, and a real stored in the
        // column would read back as an integer, differing from the file.
        if (value is! int || (value != 0 && value != 1)) {
          throw bad('not 0 or 1');
        }
        return value;
      case SyncColumnType.real:
        if (value is! num || !value.isFinite) {
          throw bad('not a finite number');
        }
        return value.toDouble();
    }
  }

  static String _nonEmptyString(Object? value, String field) {
    if (value is! String || value.isEmpty) {
      throw PantryPayloadException(
        PantryPayloadProblem.malformed,
        '$field is not a non-empty string',
      );
    }
    return value;
  }

  static bool _sameKeys(Iterable<String> keys, Set<String> expected) {
    final set = keys.toSet();
    return set.length == expected.length && set.containsAll(expected);
  }
}

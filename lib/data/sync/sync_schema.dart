/// What travels in the shared pantry file, and how two versions of a row are
/// ordered (ADR-11, D3).
///
/// The sync layer works on **raw rows**: `Map<String, Object?>` keyed by SQL
/// column name, holding exactly the values SQLite stores (`int` for
/// integers, booleans and drift `DateTime`s, which are unix seconds; `double`
/// for reals; `String`; `null`). No drift data class sits in between, so a
/// row read from the database, written to the file, read back and applied
/// elsewhere is the same row, metadata included, without any conversion of
/// time zone, precision or type ("righe complete, con i metadati come sono
/// nel database").
library;

import 'dart:collection';
import 'dart:convert';

/// A raw row, keyed by SQL column name.
typedef SyncRow = Map<String, Object?>;

/// Storage class of a synced column, as the file and the validator see it.
enum SyncColumnType {
  /// `TEXT`.
  text,

  /// `INTEGER`.
  integer,

  /// `REAL`; the file may spell an integral value without a fraction.
  real,

  /// drift `BoolColumn`: `INTEGER` restricted to 0 and 1.
  boolean,

  /// drift `DateTimeColumn`: `INTEGER` unix seconds.
  dateTime,
}

/// One column of a synced table.
class SyncColumnSpec {
  /// Describes the column [name].
  const SyncColumnSpec(
    this.name,
    this.type, {
    this.nullable = false,
    this.minLength,
    this.maxLength,
  });

  /// SQL name.
  final String name;

  /// Storage class.
  final SyncColumnType type;

  /// Whether `NULL` is allowed.
  final bool nullable;

  /// For [SyncColumnType.text]: the drift `withLength` bounds, enforced by the
  /// validator because the sync applier writes with raw SQL, which bypasses
  /// drift's Dart-side length checks.
  final int? minLength;

  /// See [minLength].
  final int? maxLength;
}

/// A foreign key between synced tables, for the FK-aware parts of the sync:
/// materializing referenced tombstones, keeping referenced rows out of the
/// stubs, and the purge order.
class SyncReference {
  /// [column] of the owning table references `id` of [table].
  const SyncReference(this.column, this.table);

  /// Referencing column.
  final String column;

  /// Referenced table.
  final String table;
}

/// One synced table.
class SyncTableSpec {
  /// Describes the synced table [name].
  const SyncTableSpec({
    required this.name,
    required this.contentColumns,
    this.references = const <SyncReference>[],
    this.deviceLocalColumns = const <String>[],
  });

  /// SQL name, also the key of the table in the file's `rows` object.
  final String name;

  /// The shared user-facing columns, `id` first. Together with
  /// [metadataColumns] they are exactly the columns of a full row in the
  /// file.
  final List<SyncColumnSpec> contentColumns;

  /// Foreign keys towards other synced tables.
  final List<SyncReference> references;

  /// Columns of the table that are **per device** and therefore never in the
  /// file, never compared and never written by the applier.
  ///
  /// Today only `status_rules.threshold_days`: the "expiring" threshold stays
  /// per device (decision 5 at the acceptance of ADR-11).
  final List<String> deviceLocalColumns;

  /// Every column of a full row in the file: content, then metadata.
  List<SyncColumnSpec> get payloadColumns => [
    ...contentColumns,
    ...metadataColumns,
  ];

  /// Names of [payloadColumns].
  List<String> get payloadColumnNames => [
    for (final column in payloadColumns) column.name,
  ];
}

/// The `SyncColumns` metadata, common to every synced table.
const List<SyncColumnSpec> metadataColumns = <SyncColumnSpec>[
  SyncColumnSpec('updated_at', SyncColumnType.dateTime),
  SyncColumnSpec('deleted_at', SyncColumnType.dateTime, nullable: true),
  SyncColumnSpec('sync_version', SyncColumnType.integer),
  SyncColumnSpec(
    'source_device_id',
    SyncColumnType.text,
    minLength: 1,
    maxLength: 64,
  ),
];

/// The keys of a **stub**: a tombstone older than the retention, kept in the
/// file forever without its payload (ADR-11, D3).
const List<String> stubColumnNames = <String>[
  'id',
  'updated_at',
  'deleted_at',
  'sync_version',
  'source_device_id',
];

const SyncColumnSpec _id = SyncColumnSpec(
  'id',
  SyncColumnType.text,
  minLength: 1,
  maxLength: 64,
);

/// `locations`.
const SyncTableSpec locationsSpec = SyncTableSpec(
  name: 'locations',
  contentColumns: [
    _id,
    SyncColumnSpec('name', SyncColumnType.text, minLength: 1, maxLength: 100),
    SyncColumnSpec(
      'color_key',
      SyncColumnType.text,
      nullable: true,
      minLength: 1,
      maxLength: 40,
    ),
    SyncColumnSpec('is_built_in', SyncColumnType.boolean),
    SyncColumnSpec('sort_order', SyncColumnType.integer),
  ],
);

/// `categories`.
const SyncTableSpec categoriesSpec = SyncTableSpec(
  name: 'categories',
  contentColumns: [
    _id,
    SyncColumnSpec('name', SyncColumnType.text, minLength: 1, maxLength: 100),
    SyncColumnSpec(
      'off_tag',
      SyncColumnType.text,
      nullable: true,
      minLength: 1,
      maxLength: 120,
    ),
    SyncColumnSpec('is_built_in', SyncColumnType.boolean),
    SyncColumnSpec('sort_order', SyncColumnType.integer),
    SyncColumnSpec(
      'default_location_id',
      SyncColumnType.text,
      nullable: true,
      minLength: 1,
      maxLength: 64,
    ),
  ],
  references: [SyncReference('default_location_id', 'locations')],
);

/// `status_rules`. `threshold_days` is per device: see
/// [SyncTableSpec.deviceLocalColumns].
const SyncTableSpec statusRulesSpec = SyncTableSpec(
  name: 'status_rules',
  contentColumns: [
    _id,
    SyncColumnSpec(
      'status_key',
      SyncColumnType.text,
      minLength: 1,
      maxLength: 40,
    ),
    SyncColumnSpec('name', SyncColumnType.text, minLength: 1, maxLength: 100),
    SyncColumnSpec('is_built_in', SyncColumnType.boolean),
    SyncColumnSpec('sort_order', SyncColumnType.integer),
  ],
  deviceLocalColumns: ['threshold_days'],
);

/// `product_items`.
const SyncTableSpec productItemsSpec = SyncTableSpec(
  name: 'product_items',
  contentColumns: [
    _id,
    SyncColumnSpec('name', SyncColumnType.text, minLength: 1, maxLength: 200),
    SyncColumnSpec(
      'brand',
      SyncColumnType.text,
      nullable: true,
      maxLength: 200,
    ),
    SyncColumnSpec(
      'barcode',
      SyncColumnType.text,
      nullable: true,
      maxLength: 64,
    ),
    SyncColumnSpec(
      'category_id',
      SyncColumnType.text,
      minLength: 1,
      maxLength: 64,
    ),
    SyncColumnSpec(
      'location_id',
      SyncColumnType.text,
      minLength: 1,
      maxLength: 64,
    ),
    SyncColumnSpec('quantity', SyncColumnType.real),
    SyncColumnSpec('unit', SyncColumnType.text, minLength: 1, maxLength: 20),
    SyncColumnSpec('expiry_date', SyncColumnType.dateTime, nullable: true),
    SyncColumnSpec('added_at', SyncColumnType.dateTime),
    SyncColumnSpec(
      'image_path',
      SyncColumnType.text,
      nullable: true,
      maxLength: 500,
    ),
    SyncColumnSpec(
      'notes',
      SyncColumnType.text,
      nullable: true,
      maxLength: 2000,
    ),
  ],
  references: [
    SyncReference('category_id', 'categories'),
    SyncReference('location_id', 'locations'),
  ],
);

/// The synced tables, **parents first**: the order rows are applied in and
/// the order of the file's `rows` object. Purges run in the reverse order.
const List<SyncTableSpec> syncTables = <SyncTableSpec>[
  locationsSpec,
  categoriesSpec,
  statusRulesSpec,
  productItemsSpec,
];

/// Looks up the spec of [table].
SyncTableSpec syncTableSpec(String table) =>
    syncTables.firstWhere((spec) => spec.name == table);

/// Whether [row] is a tombstone (full or stub).
bool isTombstone(SyncRow row) => row['deleted_at'] != null;

/// Whether [row] is a stub: a tombstone carrying only [stubColumnNames].
///
/// A full row of any synced table has more columns than a stub, and the
/// validator admits only those two shapes, so the column count decides.
bool isStub(SyncRow row) =>
    isTombstone(row) && row.length == stubColumnNames.length;

/// The position of a row version in the last-writer-wins order (ADR-11, D3):
/// `(updated_at, source_device_id, canonical content)`, compared
/// lexicographically.
///
/// The canonical content is not needed in normal operation, but it makes the
/// order **total**: two different versions can never compare equal, so every
/// device picks the same winner even if a bug ever produced two contents with
/// the same metadata. `sync_version` is deliberately not part of it: a
/// last-writer-wins on a counter would make whoever modified *more often*
/// win, not whoever modified *last*.
class SyncRowKey implements Comparable<SyncRowKey> {
  /// The key of [row] in [spec].
  factory SyncRowKey.of(SyncTableSpec spec, SyncRow row) => SyncRowKey._(
    row['updated_at']! as int,
    row['source_device_id']! as String,
    canonicalContent(spec, row),
  );

  const SyncRowKey._(this.updatedAt, this.sourceDeviceId, this.canonical);

  /// `updated_at`, unix seconds.
  final int updatedAt;

  /// `source_device_id`.
  final String sourceDeviceId;

  /// See [canonicalContent].
  final String canonical;

  @override
  int compareTo(SyncRowKey other) {
    final byTime = updatedAt.compareTo(other.updatedAt);
    if (byTime != 0) {
      return byTime;
    }
    final byDevice = sourceDeviceId.compareTo(other.sourceDeviceId);
    if (byDevice != 0) {
      return byDevice;
    }
    return canonical.compareTo(other.canonical);
  }

  /// Whether this version strictly dominates [other].
  bool operator >(SyncRowKey other) => compareTo(other) > 0;

  @override
  bool operator ==(Object other) =>
      other is SyncRowKey && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(updatedAt, sourceDeviceId, canonical);

  @override
  String toString() => 'SyncRowKey($updatedAt, $sourceDeviceId, $canonical)';
}

/// The canonical content of [row]: its JSON with sorted keys.
///
/// * A live row: every content column (no metadata, no device-local column).
/// * A tombstone, full or stub: only `{deleted_at, id}`. What a deleted row
///   contained no longer matters, and this way a stub and the full tombstone
///   it was made from have the same key, so turning one into the other never
///   looks like a change.
String canonicalContent(SyncTableSpec spec, SyncRow row) {
  final content = SplayTreeMap<String, Object?>();
  if (isTombstone(row)) {
    content['deleted_at'] = row['deleted_at'];
    content['id'] = row['id'];
  } else {
    for (final column in spec.contentColumns) {
      content[column.name] = row[column.name];
    }
  }
  return jsonEncode(content);
}

/// Normalizes a raw value read from SQLite or decoded from JSON to the one
/// representation the sync compares and writes: `double` for reals, `int`
/// for every integer-backed type.
Object? normalizeSyncValue(SyncColumnSpec column, Object? value) {
  if (value == null) {
    return null;
  }
  if (column.type == SyncColumnType.real && value is num) {
    return value.toDouble();
  }
  return value;
}

/// Returns the shared part of a database row [row] of [spec]: the payload
/// columns only (device-local columns dropped), normalized.
SyncRow payloadRowFrom(SyncTableSpec spec, Map<String, Object?> row) => {
  for (final column in spec.payloadColumns)
    column.name: normalizeSyncValue(column, row[column.name]),
};

/// Returns the stub of the tombstone [row].
SyncRow stubOf(SyncRow row) => {
  for (final name in stubColumnNames) name: row[name],
};

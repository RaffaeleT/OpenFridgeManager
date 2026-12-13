// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $LocationsTable extends Locations
    with TableInfo<$LocationsTable, Location> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncVersionMeta = const VerificationMeta(
    'syncVersion',
  );
  @override
  late final GeneratedColumn<int> syncVersion = GeneratedColumn<int>(
    'sync_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceDeviceIdMeta = const VerificationMeta(
    'sourceDeviceId',
  );
  @override
  late final GeneratedColumn<String> sourceDeviceId = GeneratedColumn<String>(
    'source_device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorKeyMeta = const VerificationMeta(
    'colorKey',
  );
  @override
  late final GeneratedColumn<String> colorKey = GeneratedColumn<String>(
    'color_key',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    name,
    colorKey,
    isBuiltIn,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'locations';
  @override
  VerificationContext validateIntegrity(
    Insertable<Location> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('sync_version')) {
      context.handle(
        _syncVersionMeta,
        syncVersion.isAcceptableOrUnknown(
          data['sync_version']!,
          _syncVersionMeta,
        ),
      );
    }
    if (data.containsKey('source_device_id')) {
      context.handle(
        _sourceDeviceIdMeta,
        sourceDeviceId.isAcceptableOrUnknown(
          data['source_device_id']!,
          _sourceDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceDeviceIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('color_key')) {
      context.handle(
        _colorKeyMeta,
        colorKey.isAcceptableOrUnknown(data['color_key']!, _colorKeyMeta),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Location map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Location(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      syncVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_version'],
      )!,
      sourceDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_device_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      colorKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_key'],
      ),
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $LocationsTable createAlias(String alias) {
    return $LocationsTable(attachedDatabase, alias);
  }
}

class Location extends DataClass implements Insertable<Location> {
  /// Timestamp of the last local mutation of this row.
  final DateTime updatedAt;

  /// Soft delete tombstone: non-null means the row is deleted for all
  /// user-facing purposes, but still exists so the deletion can be synced.
  final DateTime? deletedAt;

  /// Per-record monotonic counter, incremented on every local mutation.
  final int syncVersion;

  /// Identifier of the device that performed the last mutation.
  final String sourceDeviceId;

  /// Stable identifier. Deterministic for built-in rows, uuid for user rows.
  final String id;

  /// Display name. Editable by the user, even for built-in rows.
  final String name;

  /// Machine-readable key for built-in rows (`fridge`, `freezer`, `pantry`,
  /// `cellar`), used to map a row onto its `SemanticColors` entry. Null for
  /// user-created locations, which fall back to a neutral color.
  final String? colorKey;

  /// Whether this row was created by the built-in seed. Built-in rows can be
  /// renamed but not deleted, so that product foreign keys never dangle.
  final bool isBuiltIn;

  /// Manual ordering position for list views.
  final int sortOrder;
  const Location({
    required this.updatedAt,
    this.deletedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    required this.id,
    required this.name,
    this.colorKey,
    required this.isBuiltIn,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sync_version'] = Variable<int>(syncVersion);
    map['source_device_id'] = Variable<String>(sourceDeviceId);
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || colorKey != null) {
      map['color_key'] = Variable<String>(colorKey);
    }
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  LocationsCompanion toCompanion(bool nullToAbsent) {
    return LocationsCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncVersion: Value(syncVersion),
      sourceDeviceId: Value(sourceDeviceId),
      id: Value(id),
      name: Value(name),
      colorKey: colorKey == null && nullToAbsent
          ? const Value.absent()
          : Value(colorKey),
      isBuiltIn: Value(isBuiltIn),
      sortOrder: Value(sortOrder),
    );
  }

  factory Location.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Location(
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncVersion: serializer.fromJson<int>(json['syncVersion']),
      sourceDeviceId: serializer.fromJson<String>(json['sourceDeviceId']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      colorKey: serializer.fromJson<String?>(json['colorKey']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncVersion': serializer.toJson<int>(syncVersion),
      'sourceDeviceId': serializer.toJson<String>(sourceDeviceId),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'colorKey': serializer.toJson<String?>(colorKey),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  Location copyWith({
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    int? syncVersion,
    String? sourceDeviceId,
    String? id,
    String? name,
    Value<String?> colorKey = const Value.absent(),
    bool? isBuiltIn,
    int? sortOrder,
  }) => Location(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncVersion: syncVersion ?? this.syncVersion,
    sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
    id: id ?? this.id,
    name: name ?? this.name,
    colorKey: colorKey.present ? colorKey.value : this.colorKey,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Location copyWithCompanion(LocationsCompanion data) {
    return Location(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncVersion: data.syncVersion.present
          ? data.syncVersion.value
          : this.syncVersion,
      sourceDeviceId: data.sourceDeviceId.present
          ? data.sourceDeviceId.value
          : this.sourceDeviceId,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      colorKey: data.colorKey.present ? data.colorKey.value : this.colorKey,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Location(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorKey: $colorKey, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    name,
    colorKey,
    isBuiltIn,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Location &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncVersion == this.syncVersion &&
          other.sourceDeviceId == this.sourceDeviceId &&
          other.id == this.id &&
          other.name == this.name &&
          other.colorKey == this.colorKey &&
          other.isBuiltIn == this.isBuiltIn &&
          other.sortOrder == this.sortOrder);
}

class LocationsCompanion extends UpdateCompanion<Location> {
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> syncVersion;
  final Value<String> sourceDeviceId;
  final Value<String> id;
  final Value<String> name;
  final Value<String?> colorKey;
  final Value<bool> isBuiltIn;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const LocationsCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    this.sourceDeviceId = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.colorKey = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocationsCompanion.insert({
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    required String sourceDeviceId,
    required String id,
    required String name,
    this.colorKey = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : updatedAt = Value(updatedAt),
       sourceDeviceId = Value(sourceDeviceId),
       id = Value(id),
       name = Value(name);
  static Insertable<Location> custom({
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? syncVersion,
    Expression<String>? sourceDeviceId,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? colorKey,
    Expression<bool>? isBuiltIn,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncVersion != null) 'sync_version': syncVersion,
      if (sourceDeviceId != null) 'source_device_id': sourceDeviceId,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (colorKey != null) 'color_key': colorKey,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocationsCompanion copyWith({
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? syncVersion,
    Value<String>? sourceDeviceId,
    Value<String>? id,
    Value<String>? name,
    Value<String?>? colorKey,
    Value<bool>? isBuiltIn,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return LocationsCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
      id: id ?? this.id,
      name: name ?? this.name,
      colorKey: colorKey ?? this.colorKey,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (syncVersion.present) {
      map['sync_version'] = Variable<int>(syncVersion.value);
    }
    if (sourceDeviceId.present) {
      map['source_device_id'] = Variable<String>(sourceDeviceId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (colorKey.present) {
      map['color_key'] = Variable<String>(colorKey.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LocationsCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('colorKey: $colorKey, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, Category> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncVersionMeta = const VerificationMeta(
    'syncVersion',
  );
  @override
  late final GeneratedColumn<int> syncVersion = GeneratedColumn<int>(
    'sync_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceDeviceIdMeta = const VerificationMeta(
    'sourceDeviceId',
  );
  @override
  late final GeneratedColumn<String> sourceDeviceId = GeneratedColumn<String>(
    'source_device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _offTagMeta = const VerificationMeta('offTag');
  @override
  late final GeneratedColumn<String> offTag = GeneratedColumn<String>(
    'off_tag',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 120,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _defaultLocationIdMeta = const VerificationMeta(
    'defaultLocationId',
  );
  @override
  late final GeneratedColumn<String> defaultLocationId =
      GeneratedColumn<String>(
        'default_location_id',
        aliasedName,
        true,
        additionalChecks: GeneratedColumn.checkTextLength(
          minTextLength: 1,
          maxTextLength: 64,
        ),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES locations (id) ON DELETE SET NULL',
        ),
      );
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    name,
    offTag,
    isBuiltIn,
    sortOrder,
    defaultLocationId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<Category> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('sync_version')) {
      context.handle(
        _syncVersionMeta,
        syncVersion.isAcceptableOrUnknown(
          data['sync_version']!,
          _syncVersionMeta,
        ),
      );
    }
    if (data.containsKey('source_device_id')) {
      context.handle(
        _sourceDeviceIdMeta,
        sourceDeviceId.isAcceptableOrUnknown(
          data['source_device_id']!,
          _sourceDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceDeviceIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('off_tag')) {
      context.handle(
        _offTagMeta,
        offTag.isAcceptableOrUnknown(data['off_tag']!, _offTagMeta),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('default_location_id')) {
      context.handle(
        _defaultLocationIdMeta,
        defaultLocationId.isAcceptableOrUnknown(
          data['default_location_id']!,
          _defaultLocationIdMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Category map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Category(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      syncVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_version'],
      )!,
      sourceDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_device_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      offTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}off_tag'],
      ),
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      defaultLocationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_location_id'],
      ),
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class Category extends DataClass implements Insertable<Category> {
  /// Timestamp of the last local mutation of this row.
  final DateTime updatedAt;

  /// Soft delete tombstone: non-null means the row is deleted for all
  /// user-facing purposes, but still exists so the deletion can be synced.
  final DateTime? deletedAt;

  /// Per-record monotonic counter, incremented on every local mutation.
  final int syncVersion;

  /// Identifier of the device that performed the last mutation.
  final String sourceDeviceId;

  /// Stable identifier. Deterministic for built-in rows, uuid for user rows.
  final String id;

  /// Display name, editable by the user.
  final String name;

  /// Canonical Open Food Facts category tag, e.g. `en:dairies`.
  ///
  /// Nullable because a user-created category has no OFF counterpart. Not
  /// declared unique: two local categories mapping to the same OFF tag is a
  /// user-resolvable annoyance, whereas a UNIQUE violation during a sync merge
  /// would abort the whole transaction.
  final String? offTag;

  /// Whether this row was created by the built-in seed.
  final bool isBuiltIn;

  /// Manual ordering position for list views.
  final int sortOrder;

  /// Storage location suggested by default when this category is picked in
  /// the Add flow, e.g. "Frozen foods" ↔ "Freezer".
  ///
  /// `onDelete: setNull` rather than `restrict` (contrast
  /// `ProductItems.locationId`): this is only a suggestion, so deleting the
  /// location it points to must leave the category valid, just without a
  /// suggestion, instead of blocking the location's deletion.
  final String? defaultLocationId;
  const Category({
    required this.updatedAt,
    this.deletedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    required this.id,
    required this.name,
    this.offTag,
    required this.isBuiltIn,
    required this.sortOrder,
    this.defaultLocationId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sync_version'] = Variable<int>(syncVersion);
    map['source_device_id'] = Variable<String>(sourceDeviceId);
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || offTag != null) {
      map['off_tag'] = Variable<String>(offTag);
    }
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || defaultLocationId != null) {
      map['default_location_id'] = Variable<String>(defaultLocationId);
    }
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncVersion: Value(syncVersion),
      sourceDeviceId: Value(sourceDeviceId),
      id: Value(id),
      name: Value(name),
      offTag: offTag == null && nullToAbsent
          ? const Value.absent()
          : Value(offTag),
      isBuiltIn: Value(isBuiltIn),
      sortOrder: Value(sortOrder),
      defaultLocationId: defaultLocationId == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultLocationId),
    );
  }

  factory Category.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Category(
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncVersion: serializer.fromJson<int>(json['syncVersion']),
      sourceDeviceId: serializer.fromJson<String>(json['sourceDeviceId']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      offTag: serializer.fromJson<String?>(json['offTag']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      defaultLocationId: serializer.fromJson<String?>(
        json['defaultLocationId'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncVersion': serializer.toJson<int>(syncVersion),
      'sourceDeviceId': serializer.toJson<String>(sourceDeviceId),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'offTag': serializer.toJson<String?>(offTag),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'defaultLocationId': serializer.toJson<String?>(defaultLocationId),
    };
  }

  Category copyWith({
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    int? syncVersion,
    String? sourceDeviceId,
    String? id,
    String? name,
    Value<String?> offTag = const Value.absent(),
    bool? isBuiltIn,
    int? sortOrder,
    Value<String?> defaultLocationId = const Value.absent(),
  }) => Category(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncVersion: syncVersion ?? this.syncVersion,
    sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
    id: id ?? this.id,
    name: name ?? this.name,
    offTag: offTag.present ? offTag.value : this.offTag,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    sortOrder: sortOrder ?? this.sortOrder,
    defaultLocationId: defaultLocationId.present
        ? defaultLocationId.value
        : this.defaultLocationId,
  );
  Category copyWithCompanion(CategoriesCompanion data) {
    return Category(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncVersion: data.syncVersion.present
          ? data.syncVersion.value
          : this.syncVersion,
      sourceDeviceId: data.sourceDeviceId.present
          ? data.sourceDeviceId.value
          : this.sourceDeviceId,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      offTag: data.offTag.present ? data.offTag.value : this.offTag,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      defaultLocationId: data.defaultLocationId.present
          ? data.defaultLocationId.value
          : this.defaultLocationId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Category(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('offTag: $offTag, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('defaultLocationId: $defaultLocationId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    name,
    offTag,
    isBuiltIn,
    sortOrder,
    defaultLocationId,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Category &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncVersion == this.syncVersion &&
          other.sourceDeviceId == this.sourceDeviceId &&
          other.id == this.id &&
          other.name == this.name &&
          other.offTag == this.offTag &&
          other.isBuiltIn == this.isBuiltIn &&
          other.sortOrder == this.sortOrder &&
          other.defaultLocationId == this.defaultLocationId);
}

class CategoriesCompanion extends UpdateCompanion<Category> {
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> syncVersion;
  final Value<String> sourceDeviceId;
  final Value<String> id;
  final Value<String> name;
  final Value<String?> offTag;
  final Value<bool> isBuiltIn;
  final Value<int> sortOrder;
  final Value<String?> defaultLocationId;
  final Value<int> rowid;
  const CategoriesCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    this.sourceDeviceId = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.offTag = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.defaultLocationId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CategoriesCompanion.insert({
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    required String sourceDeviceId,
    required String id,
    required String name,
    this.offTag = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.defaultLocationId = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : updatedAt = Value(updatedAt),
       sourceDeviceId = Value(sourceDeviceId),
       id = Value(id),
       name = Value(name);
  static Insertable<Category> custom({
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? syncVersion,
    Expression<String>? sourceDeviceId,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? offTag,
    Expression<bool>? isBuiltIn,
    Expression<int>? sortOrder,
    Expression<String>? defaultLocationId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncVersion != null) 'sync_version': syncVersion,
      if (sourceDeviceId != null) 'source_device_id': sourceDeviceId,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (offTag != null) 'off_tag': offTag,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (defaultLocationId != null) 'default_location_id': defaultLocationId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CategoriesCompanion copyWith({
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? syncVersion,
    Value<String>? sourceDeviceId,
    Value<String>? id,
    Value<String>? name,
    Value<String?>? offTag,
    Value<bool>? isBuiltIn,
    Value<int>? sortOrder,
    Value<String?>? defaultLocationId,
    Value<int>? rowid,
  }) {
    return CategoriesCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
      id: id ?? this.id,
      name: name ?? this.name,
      offTag: offTag ?? this.offTag,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      sortOrder: sortOrder ?? this.sortOrder,
      defaultLocationId: defaultLocationId ?? this.defaultLocationId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (syncVersion.present) {
      map['sync_version'] = Variable<int>(syncVersion.value);
    }
    if (sourceDeviceId.present) {
      map['source_device_id'] = Variable<String>(sourceDeviceId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (offTag.present) {
      map['off_tag'] = Variable<String>(offTag.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (defaultLocationId.present) {
      map['default_location_id'] = Variable<String>(defaultLocationId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('offTag: $offTag, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('defaultLocationId: $defaultLocationId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ProductItemsTable extends ProductItems
    with TableInfo<$ProductItemsTable, ProductItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProductItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncVersionMeta = const VerificationMeta(
    'syncVersion',
  );
  @override
  late final GeneratedColumn<int> syncVersion = GeneratedColumn<int>(
    'sync_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceDeviceIdMeta = const VerificationMeta(
    'sourceDeviceId',
  );
  @override
  late final GeneratedColumn<String> sourceDeviceId = GeneratedColumn<String>(
    'source_device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 200),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 64),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<String> categoryId = GeneratedColumn<String>(
    'category_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _locationIdMeta = const VerificationMeta(
    'locationId',
  );
  @override
  late final GeneratedColumn<String> locationId = GeneratedColumn<String>(
    'location_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES locations (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 20,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pcs'),
  );
  static const VerificationMeta _expiryDateMeta = const VerificationMeta(
    'expiryDate',
  );
  @override
  late final GeneratedColumn<DateTime> expiryDate = GeneratedColumn<DateTime>(
    'expiry_date',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta(
    'addedAt',
  );
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _imagePathMeta = const VerificationMeta(
    'imagePath',
  );
  @override
  late final GeneratedColumn<String> imagePath = GeneratedColumn<String>(
    'image_path',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 500),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 2000),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    name,
    brand,
    barcode,
    categoryId,
    locationId,
    quantity,
    unit,
    expiryDate,
    addedAt,
    imagePath,
    notes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'product_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProductItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('sync_version')) {
      context.handle(
        _syncVersionMeta,
        syncVersion.isAcceptableOrUnknown(
          data['sync_version']!,
          _syncVersionMeta,
        ),
      );
    }
    if (data.containsKey('source_device_id')) {
      context.handle(
        _sourceDeviceIdMeta,
        sourceDeviceId.isAcceptableOrUnknown(
          data['source_device_id']!,
          _sourceDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceDeviceIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('location_id')) {
      context.handle(
        _locationIdMeta,
        locationId.isAcceptableOrUnknown(data['location_id']!, _locationIdMeta),
      );
    } else if (isInserting) {
      context.missing(_locationIdMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
        _expiryDateMeta,
        expiryDate.isAcceptableOrUnknown(data['expiry_date']!, _expiryDateMeta),
      );
    }
    if (data.containsKey('added_at')) {
      context.handle(
        _addedAtMeta,
        addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('image_path')) {
      context.handle(
        _imagePathMeta,
        imagePath.isAcceptableOrUnknown(data['image_path']!, _imagePathMeta),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ProductItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProductItem(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      syncVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_version'],
      )!,
      sourceDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_device_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      ),
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      ),
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category_id'],
      )!,
      locationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_id'],
      )!,
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}quantity'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      )!,
      expiryDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expiry_date'],
      ),
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      imagePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_path'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
    );
  }

  @override
  $ProductItemsTable createAlias(String alias) {
    return $ProductItemsTable(attachedDatabase, alias);
  }
}

class ProductItem extends DataClass implements Insertable<ProductItem> {
  /// Timestamp of the last local mutation of this row.
  final DateTime updatedAt;

  /// Soft delete tombstone: non-null means the row is deleted for all
  /// user-facing purposes, but still exists so the deletion can be synced.
  final DateTime? deletedAt;

  /// Per-record monotonic counter, incremented on every local mutation.
  final int syncVersion;

  /// Identifier of the device that performed the last mutation.
  final String sourceDeviceId;

  /// Random uuid v4, generated on the device that creates the item.
  final String id;

  /// Product name, either from Open Food Facts or typed by the user.
  final String name;

  /// Brand, when known.
  final String? brand;

  /// EAN/UPC barcode. Not unique: the user can legitimately own several
  /// identical items (two of the same yogurt with different expiry dates).
  final String? barcode;

  /// Category this item belongs to.
  ///
  /// `onDelete: restrict` — a category that is still referenced cannot be hard
  /// deleted. Settings performs a *soft* delete on taxonomy rows, so this
  /// constraint only fires on programming errors, which is exactly when we want
  /// it to fail loudly rather than cascade product loss.
  final String categoryId;

  /// Storage location of this item.
  final String locationId;

  /// How many units of this product are stored.
  final double quantity;

  /// Unit of [quantity] (`pcs`, `g`, `ml`, ...).
  final String unit;

  /// Expiry date. Nullable: not every product carries one, and an item without
  /// an expiry date is always considered fresh.
  final DateTime? expiryDate;

  /// When the item was added to the inventory.
  final DateTime addedAt;

  /// Local filesystem path of the product photo, if any.
  ///
  /// Stored as a path rather than a blob to keep the database small and the
  /// Drive sync payload manageable; the image itself is not synced in v1.
  final String? imagePath;

  /// Free-form user notes.
  final String? notes;
  const ProductItem({
    required this.updatedAt,
    this.deletedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    required this.id,
    required this.name,
    this.brand,
    this.barcode,
    required this.categoryId,
    required this.locationId,
    required this.quantity,
    required this.unit,
    this.expiryDate,
    required this.addedAt,
    this.imagePath,
    this.notes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sync_version'] = Variable<int>(syncVersion);
    map['source_device_id'] = Variable<String>(sourceDeviceId);
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    map['category_id'] = Variable<String>(categoryId);
    map['location_id'] = Variable<String>(locationId);
    map['quantity'] = Variable<double>(quantity);
    map['unit'] = Variable<String>(unit);
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<DateTime>(expiryDate);
    }
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || imagePath != null) {
      map['image_path'] = Variable<String>(imagePath);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    return map;
  }

  ProductItemsCompanion toCompanion(bool nullToAbsent) {
    return ProductItemsCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncVersion: Value(syncVersion),
      sourceDeviceId: Value(sourceDeviceId),
      id: Value(id),
      name: Value(name),
      brand: brand == null && nullToAbsent
          ? const Value.absent()
          : Value(brand),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      categoryId: Value(categoryId),
      locationId: Value(locationId),
      quantity: Value(quantity),
      unit: Value(unit),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      addedAt: Value(addedAt),
      imagePath: imagePath == null && nullToAbsent
          ? const Value.absent()
          : Value(imagePath),
      notes: notes == null && nullToAbsent
          ? const Value.absent()
          : Value(notes),
    );
  }

  factory ProductItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ProductItem(
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncVersion: serializer.fromJson<int>(json['syncVersion']),
      sourceDeviceId: serializer.fromJson<String>(json['sourceDeviceId']),
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String?>(json['brand']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      categoryId: serializer.fromJson<String>(json['categoryId']),
      locationId: serializer.fromJson<String>(json['locationId']),
      quantity: serializer.fromJson<double>(json['quantity']),
      unit: serializer.fromJson<String>(json['unit']),
      expiryDate: serializer.fromJson<DateTime?>(json['expiryDate']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      imagePath: serializer.fromJson<String?>(json['imagePath']),
      notes: serializer.fromJson<String?>(json['notes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncVersion': serializer.toJson<int>(syncVersion),
      'sourceDeviceId': serializer.toJson<String>(sourceDeviceId),
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String?>(brand),
      'barcode': serializer.toJson<String?>(barcode),
      'categoryId': serializer.toJson<String>(categoryId),
      'locationId': serializer.toJson<String>(locationId),
      'quantity': serializer.toJson<double>(quantity),
      'unit': serializer.toJson<String>(unit),
      'expiryDate': serializer.toJson<DateTime?>(expiryDate),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'imagePath': serializer.toJson<String?>(imagePath),
      'notes': serializer.toJson<String?>(notes),
    };
  }

  ProductItem copyWith({
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    int? syncVersion,
    String? sourceDeviceId,
    String? id,
    String? name,
    Value<String?> brand = const Value.absent(),
    Value<String?> barcode = const Value.absent(),
    String? categoryId,
    String? locationId,
    double? quantity,
    String? unit,
    Value<DateTime?> expiryDate = const Value.absent(),
    DateTime? addedAt,
    Value<String?> imagePath = const Value.absent(),
    Value<String?> notes = const Value.absent(),
  }) => ProductItem(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncVersion: syncVersion ?? this.syncVersion,
    sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
    id: id ?? this.id,
    name: name ?? this.name,
    brand: brand.present ? brand.value : this.brand,
    barcode: barcode.present ? barcode.value : this.barcode,
    categoryId: categoryId ?? this.categoryId,
    locationId: locationId ?? this.locationId,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
    addedAt: addedAt ?? this.addedAt,
    imagePath: imagePath.present ? imagePath.value : this.imagePath,
    notes: notes.present ? notes.value : this.notes,
  );
  ProductItem copyWithCompanion(ProductItemsCompanion data) {
    return ProductItem(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncVersion: data.syncVersion.present
          ? data.syncVersion.value
          : this.syncVersion,
      sourceDeviceId: data.sourceDeviceId.present
          ? data.sourceDeviceId.value
          : this.sourceDeviceId,
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      locationId: data.locationId.present
          ? data.locationId.value
          : this.locationId,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      unit: data.unit.present ? data.unit.value : this.unit,
      expiryDate: data.expiryDate.present
          ? data.expiryDate.value
          : this.expiryDate,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      imagePath: data.imagePath.present ? data.imagePath.value : this.imagePath,
      notes: data.notes.present ? data.notes.value : this.notes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ProductItem(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('barcode: $barcode, ')
          ..write('categoryId: $categoryId, ')
          ..write('locationId: $locationId, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('addedAt: $addedAt, ')
          ..write('imagePath: $imagePath, ')
          ..write('notes: $notes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    name,
    brand,
    barcode,
    categoryId,
    locationId,
    quantity,
    unit,
    expiryDate,
    addedAt,
    imagePath,
    notes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ProductItem &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncVersion == this.syncVersion &&
          other.sourceDeviceId == this.sourceDeviceId &&
          other.id == this.id &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.barcode == this.barcode &&
          other.categoryId == this.categoryId &&
          other.locationId == this.locationId &&
          other.quantity == this.quantity &&
          other.unit == this.unit &&
          other.expiryDate == this.expiryDate &&
          other.addedAt == this.addedAt &&
          other.imagePath == this.imagePath &&
          other.notes == this.notes);
}

class ProductItemsCompanion extends UpdateCompanion<ProductItem> {
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> syncVersion;
  final Value<String> sourceDeviceId;
  final Value<String> id;
  final Value<String> name;
  final Value<String?> brand;
  final Value<String?> barcode;
  final Value<String> categoryId;
  final Value<String> locationId;
  final Value<double> quantity;
  final Value<String> unit;
  final Value<DateTime?> expiryDate;
  final Value<DateTime> addedAt;
  final Value<String?> imagePath;
  final Value<String?> notes;
  final Value<int> rowid;
  const ProductItemsCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    this.sourceDeviceId = const Value.absent(),
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.barcode = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.locationId = const Value.absent(),
    this.quantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.imagePath = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ProductItemsCompanion.insert({
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    required String sourceDeviceId,
    required String id,
    required String name,
    this.brand = const Value.absent(),
    this.barcode = const Value.absent(),
    required String categoryId,
    required String locationId,
    this.quantity = const Value.absent(),
    this.unit = const Value.absent(),
    this.expiryDate = const Value.absent(),
    required DateTime addedAt,
    this.imagePath = const Value.absent(),
    this.notes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : updatedAt = Value(updatedAt),
       sourceDeviceId = Value(sourceDeviceId),
       id = Value(id),
       name = Value(name),
       categoryId = Value(categoryId),
       locationId = Value(locationId),
       addedAt = Value(addedAt);
  static Insertable<ProductItem> custom({
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? syncVersion,
    Expression<String>? sourceDeviceId,
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? barcode,
    Expression<String>? categoryId,
    Expression<String>? locationId,
    Expression<double>? quantity,
    Expression<String>? unit,
    Expression<DateTime>? expiryDate,
    Expression<DateTime>? addedAt,
    Expression<String>? imagePath,
    Expression<String>? notes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncVersion != null) 'sync_version': syncVersion,
      if (sourceDeviceId != null) 'source_device_id': sourceDeviceId,
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (barcode != null) 'barcode': barcode,
      if (categoryId != null) 'category_id': categoryId,
      if (locationId != null) 'location_id': locationId,
      if (quantity != null) 'quantity': quantity,
      if (unit != null) 'unit': unit,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (addedAt != null) 'added_at': addedAt,
      if (imagePath != null) 'image_path': imagePath,
      if (notes != null) 'notes': notes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ProductItemsCompanion copyWith({
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? syncVersion,
    Value<String>? sourceDeviceId,
    Value<String>? id,
    Value<String>? name,
    Value<String?>? brand,
    Value<String?>? barcode,
    Value<String>? categoryId,
    Value<String>? locationId,
    Value<double>? quantity,
    Value<String>? unit,
    Value<DateTime?>? expiryDate,
    Value<DateTime>? addedAt,
    Value<String?>? imagePath,
    Value<String?>? notes,
    Value<int>? rowid,
  }) {
    return ProductItemsCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
      id: id ?? this.id,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      barcode: barcode ?? this.barcode,
      categoryId: categoryId ?? this.categoryId,
      locationId: locationId ?? this.locationId,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      expiryDate: expiryDate ?? this.expiryDate,
      addedAt: addedAt ?? this.addedAt,
      imagePath: imagePath ?? this.imagePath,
      notes: notes ?? this.notes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (syncVersion.present) {
      map['sync_version'] = Variable<int>(syncVersion.value);
    }
    if (sourceDeviceId.present) {
      map['source_device_id'] = Variable<String>(sourceDeviceId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<String>(categoryId.value);
    }
    if (locationId.present) {
      map['location_id'] = Variable<String>(locationId.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<DateTime>(expiryDate.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (imagePath.present) {
      map['image_path'] = Variable<String>(imagePath.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProductItemsCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('barcode: $barcode, ')
          ..write('categoryId: $categoryId, ')
          ..write('locationId: $locationId, ')
          ..write('quantity: $quantity, ')
          ..write('unit: $unit, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('addedAt: $addedAt, ')
          ..write('imagePath: $imagePath, ')
          ..write('notes: $notes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StatusRulesTable extends StatusRules
    with TableInfo<$StatusRulesTable, StatusRule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StatusRulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncVersionMeta = const VerificationMeta(
    'syncVersion',
  );
  @override
  late final GeneratedColumn<int> syncVersion = GeneratedColumn<int>(
    'sync_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _sourceDeviceIdMeta = const VerificationMeta(
    'sourceDeviceId',
  );
  @override
  late final GeneratedColumn<String> sourceDeviceId = GeneratedColumn<String>(
    'source_device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusKeyMeta = const VerificationMeta(
    'statusKey',
  );
  @override
  late final GeneratedColumn<String> statusKey = GeneratedColumn<String>(
    'status_key',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 40,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _thresholdDaysMeta = const VerificationMeta(
    'thresholdDays',
  );
  @override
  late final GeneratedColumn<int> thresholdDays = GeneratedColumn<int>(
    'threshold_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _isBuiltInMeta = const VerificationMeta(
    'isBuiltIn',
  );
  @override
  late final GeneratedColumn<bool> isBuiltIn = GeneratedColumn<bool>(
    'is_built_in',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_built_in" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    statusKey,
    name,
    thresholdDays,
    isBuiltIn,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'status_rules';
  @override
  VerificationContext validateIntegrity(
    Insertable<StatusRule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    }
    if (data.containsKey('sync_version')) {
      context.handle(
        _syncVersionMeta,
        syncVersion.isAcceptableOrUnknown(
          data['sync_version']!,
          _syncVersionMeta,
        ),
      );
    }
    if (data.containsKey('source_device_id')) {
      context.handle(
        _sourceDeviceIdMeta,
        sourceDeviceId.isAcceptableOrUnknown(
          data['source_device_id']!,
          _sourceDeviceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourceDeviceIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('status_key')) {
      context.handle(
        _statusKeyMeta,
        statusKey.isAcceptableOrUnknown(data['status_key']!, _statusKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_statusKeyMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('threshold_days')) {
      context.handle(
        _thresholdDaysMeta,
        thresholdDays.isAcceptableOrUnknown(
          data['threshold_days']!,
          _thresholdDaysMeta,
        ),
      );
    }
    if (data.containsKey('is_built_in')) {
      context.handle(
        _isBuiltInMeta,
        isBuiltIn.isAcceptableOrUnknown(data['is_built_in']!, _isBuiltInMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {statusKey},
  ];
  @override
  StatusRule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StatusRule(
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      ),
      syncVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sync_version'],
      )!,
      sourceDeviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_device_id'],
      )!,
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      statusKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_key'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      thresholdDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}threshold_days'],
      )!,
      isBuiltIn: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_built_in'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $StatusRulesTable createAlias(String alias) {
    return $StatusRulesTable(attachedDatabase, alias);
  }
}

class StatusRule extends DataClass implements Insertable<StatusRule> {
  /// Timestamp of the last local mutation of this row.
  final DateTime updatedAt;

  /// Soft delete tombstone: non-null means the row is deleted for all
  /// user-facing purposes, but still exists so the deletion can be synced.
  final DateTime? deletedAt;

  /// Per-record monotonic counter, incremented on every local mutation.
  final int syncVersion;

  /// Identifier of the device that performed the last mutation.
  final String sourceDeviceId;

  /// Stable identifier. Deterministic for the three built-in rules.
  final String id;

  /// Machine-readable key (`fresh`, `expiring`, `expired`) used to map the rule
  /// onto the [ProductStatus] enum and onto `SemanticColors`.
  ///
  /// Unique, because the status resolution logic looks rules up by key and two
  /// rows claiming the same key would make the outcome order-dependent.
  final String statusKey;

  /// Display name, editable by the user.
  final String name;

  /// Threshold in days before the expiry date at which the rule starts to
  /// apply.
  ///
  /// Only meaningful for the `expiring` rule (default 3): an item is
  /// "expiring" when it expires within this many days. `expired` uses 0 (the
  /// date is in the past) and `fresh` is the fallback when no other rule
  /// matches, so both keep 0 here.
  final int thresholdDays;

  /// Whether this row was created by the built-in seed. The three built-in
  /// rules cannot be deleted: the status resolution depends on all of them
  /// being present.
  final bool isBuiltIn;

  /// Manual ordering position for list views.
  final int sortOrder;
  const StatusRule({
    required this.updatedAt,
    this.deletedAt,
    required this.syncVersion,
    required this.sourceDeviceId,
    required this.id,
    required this.statusKey,
    required this.name,
    required this.thresholdDays,
    required this.isBuiltIn,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || deletedAt != null) {
      map['deleted_at'] = Variable<DateTime>(deletedAt);
    }
    map['sync_version'] = Variable<int>(syncVersion);
    map['source_device_id'] = Variable<String>(sourceDeviceId);
    map['id'] = Variable<String>(id);
    map['status_key'] = Variable<String>(statusKey);
    map['name'] = Variable<String>(name);
    map['threshold_days'] = Variable<int>(thresholdDays);
    map['is_built_in'] = Variable<bool>(isBuiltIn);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  StatusRulesCompanion toCompanion(bool nullToAbsent) {
    return StatusRulesCompanion(
      updatedAt: Value(updatedAt),
      deletedAt: deletedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(deletedAt),
      syncVersion: Value(syncVersion),
      sourceDeviceId: Value(sourceDeviceId),
      id: Value(id),
      statusKey: Value(statusKey),
      name: Value(name),
      thresholdDays: Value(thresholdDays),
      isBuiltIn: Value(isBuiltIn),
      sortOrder: Value(sortOrder),
    );
  }

  factory StatusRule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StatusRule(
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      deletedAt: serializer.fromJson<DateTime?>(json['deletedAt']),
      syncVersion: serializer.fromJson<int>(json['syncVersion']),
      sourceDeviceId: serializer.fromJson<String>(json['sourceDeviceId']),
      id: serializer.fromJson<String>(json['id']),
      statusKey: serializer.fromJson<String>(json['statusKey']),
      name: serializer.fromJson<String>(json['name']),
      thresholdDays: serializer.fromJson<int>(json['thresholdDays']),
      isBuiltIn: serializer.fromJson<bool>(json['isBuiltIn']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'deletedAt': serializer.toJson<DateTime?>(deletedAt),
      'syncVersion': serializer.toJson<int>(syncVersion),
      'sourceDeviceId': serializer.toJson<String>(sourceDeviceId),
      'id': serializer.toJson<String>(id),
      'statusKey': serializer.toJson<String>(statusKey),
      'name': serializer.toJson<String>(name),
      'thresholdDays': serializer.toJson<int>(thresholdDays),
      'isBuiltIn': serializer.toJson<bool>(isBuiltIn),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  StatusRule copyWith({
    DateTime? updatedAt,
    Value<DateTime?> deletedAt = const Value.absent(),
    int? syncVersion,
    String? sourceDeviceId,
    String? id,
    String? statusKey,
    String? name,
    int? thresholdDays,
    bool? isBuiltIn,
    int? sortOrder,
  }) => StatusRule(
    updatedAt: updatedAt ?? this.updatedAt,
    deletedAt: deletedAt.present ? deletedAt.value : this.deletedAt,
    syncVersion: syncVersion ?? this.syncVersion,
    sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
    id: id ?? this.id,
    statusKey: statusKey ?? this.statusKey,
    name: name ?? this.name,
    thresholdDays: thresholdDays ?? this.thresholdDays,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  StatusRule copyWithCompanion(StatusRulesCompanion data) {
    return StatusRule(
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      syncVersion: data.syncVersion.present
          ? data.syncVersion.value
          : this.syncVersion,
      sourceDeviceId: data.sourceDeviceId.present
          ? data.sourceDeviceId.value
          : this.sourceDeviceId,
      id: data.id.present ? data.id.value : this.id,
      statusKey: data.statusKey.present ? data.statusKey.value : this.statusKey,
      name: data.name.present ? data.name.value : this.name,
      thresholdDays: data.thresholdDays.present
          ? data.thresholdDays.value
          : this.thresholdDays,
      isBuiltIn: data.isBuiltIn.present ? data.isBuiltIn.value : this.isBuiltIn,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StatusRule(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('statusKey: $statusKey, ')
          ..write('name: $name, ')
          ..write('thresholdDays: $thresholdDays, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    updatedAt,
    deletedAt,
    syncVersion,
    sourceDeviceId,
    id,
    statusKey,
    name,
    thresholdDays,
    isBuiltIn,
    sortOrder,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StatusRule &&
          other.updatedAt == this.updatedAt &&
          other.deletedAt == this.deletedAt &&
          other.syncVersion == this.syncVersion &&
          other.sourceDeviceId == this.sourceDeviceId &&
          other.id == this.id &&
          other.statusKey == this.statusKey &&
          other.name == this.name &&
          other.thresholdDays == this.thresholdDays &&
          other.isBuiltIn == this.isBuiltIn &&
          other.sortOrder == this.sortOrder);
}

class StatusRulesCompanion extends UpdateCompanion<StatusRule> {
  final Value<DateTime> updatedAt;
  final Value<DateTime?> deletedAt;
  final Value<int> syncVersion;
  final Value<String> sourceDeviceId;
  final Value<String> id;
  final Value<String> statusKey;
  final Value<String> name;
  final Value<int> thresholdDays;
  final Value<bool> isBuiltIn;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const StatusRulesCompanion({
    this.updatedAt = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    this.sourceDeviceId = const Value.absent(),
    this.id = const Value.absent(),
    this.statusKey = const Value.absent(),
    this.name = const Value.absent(),
    this.thresholdDays = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StatusRulesCompanion.insert({
    required DateTime updatedAt,
    this.deletedAt = const Value.absent(),
    this.syncVersion = const Value.absent(),
    required String sourceDeviceId,
    required String id,
    required String statusKey,
    required String name,
    this.thresholdDays = const Value.absent(),
    this.isBuiltIn = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : updatedAt = Value(updatedAt),
       sourceDeviceId = Value(sourceDeviceId),
       id = Value(id),
       statusKey = Value(statusKey),
       name = Value(name);
  static Insertable<StatusRule> custom({
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? deletedAt,
    Expression<int>? syncVersion,
    Expression<String>? sourceDeviceId,
    Expression<String>? id,
    Expression<String>? statusKey,
    Expression<String>? name,
    Expression<int>? thresholdDays,
    Expression<bool>? isBuiltIn,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (updatedAt != null) 'updated_at': updatedAt,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (syncVersion != null) 'sync_version': syncVersion,
      if (sourceDeviceId != null) 'source_device_id': sourceDeviceId,
      if (id != null) 'id': id,
      if (statusKey != null) 'status_key': statusKey,
      if (name != null) 'name': name,
      if (thresholdDays != null) 'threshold_days': thresholdDays,
      if (isBuiltIn != null) 'is_built_in': isBuiltIn,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StatusRulesCompanion copyWith({
    Value<DateTime>? updatedAt,
    Value<DateTime?>? deletedAt,
    Value<int>? syncVersion,
    Value<String>? sourceDeviceId,
    Value<String>? id,
    Value<String>? statusKey,
    Value<String>? name,
    Value<int>? thresholdDays,
    Value<bool>? isBuiltIn,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return StatusRulesCompanion(
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      syncVersion: syncVersion ?? this.syncVersion,
      sourceDeviceId: sourceDeviceId ?? this.sourceDeviceId,
      id: id ?? this.id,
      statusKey: statusKey ?? this.statusKey,
      name: name ?? this.name,
      thresholdDays: thresholdDays ?? this.thresholdDays,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (syncVersion.present) {
      map['sync_version'] = Variable<int>(syncVersion.value);
    }
    if (sourceDeviceId.present) {
      map['source_device_id'] = Variable<String>(sourceDeviceId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (statusKey.present) {
      map['status_key'] = Variable<String>(statusKey.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (thresholdDays.present) {
      map['threshold_days'] = Variable<int>(thresholdDays.value);
    }
    if (isBuiltIn.present) {
      map['is_built_in'] = Variable<bool>(isBuiltIn.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StatusRulesCompanion(')
          ..write('updatedAt: $updatedAt, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('syncVersion: $syncVersion, ')
          ..write('sourceDeviceId: $sourceDeviceId, ')
          ..write('id: $id, ')
          ..write('statusKey: $statusKey, ')
          ..write('name: $name, ')
          ..write('thresholdDays: $thresholdDays, ')
          ..write('isBuiltIn: $isBuiltIn, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OffProductCacheTable extends OffProductCache
    with TableInfo<$OffProductCacheTable, OffProductCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OffProductCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _barcodeMeta = const VerificationMeta(
    'barcode',
  );
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
    'barcode',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 200,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _brandMeta = const VerificationMeta('brand');
  @override
  late final GeneratedColumn<String> brand = GeneratedColumn<String>(
    'brand',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 200),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _offCategoryTagMeta = const VerificationMeta(
    'offCategoryTag',
  );
  @override
  late final GeneratedColumn<String> offCategoryTag = GeneratedColumn<String>(
    'off_category_tag',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 120),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<String> quantity = GeneratedColumn<String>(
    'quantity',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 100),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageUrlMeta = const VerificationMeta(
    'imageUrl',
  );
  @override
  late final GeneratedColumn<String> imageUrl = GeneratedColumn<String>(
    'image_url',
    aliasedName,
    true,
    additionalChecks: GeneratedColumn.checkTextLength(maxTextLength: 500),
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    barcode,
    name,
    brand,
    offCategoryTag,
    quantity,
    imageUrl,
    rawJson,
    fetchedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'off_product_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<OffProductCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('barcode')) {
      context.handle(
        _barcodeMeta,
        barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta),
      );
    } else if (isInserting) {
      context.missing(_barcodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('brand')) {
      context.handle(
        _brandMeta,
        brand.isAcceptableOrUnknown(data['brand']!, _brandMeta),
      );
    }
    if (data.containsKey('off_category_tag')) {
      context.handle(
        _offCategoryTagMeta,
        offCategoryTag.isAcceptableOrUnknown(
          data['off_category_tag']!,
          _offCategoryTagMeta,
        ),
      );
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    }
    if (data.containsKey('image_url')) {
      context.handle(
        _imageUrlMeta,
        imageUrl.isAcceptableOrUnknown(data['image_url']!, _imageUrlMeta),
      );
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {barcode};
  @override
  OffProductCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OffProductCacheData(
      barcode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      brand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}brand'],
      ),
      offCategoryTag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}off_category_tag'],
      ),
      quantity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}quantity'],
      ),
      imageUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image_url'],
      ),
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      ),
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $OffProductCacheTable createAlias(String alias) {
    return $OffProductCacheTable(attachedDatabase, alias);
  }
}

class OffProductCacheData extends DataClass
    implements Insertable<OffProductCacheData> {
  /// EAN/UPC barcode, the natural key of the OFF catalog.
  final String barcode;

  /// Product name as reported by OFF.
  final String name;

  /// Brand as reported by OFF.
  final String? brand;

  /// Canonical OFF category tag, e.g. `en:dairies`.
  final String? offCategoryTag;

  /// Quantity string as reported by OFF (e.g. `500 g`).
  final String? quantity;

  /// Remote URL of the product image.
  final String? imageUrl;

  /// Raw JSON payload, kept so that new fields can be read later without
  /// re-fetching every cached product.
  final String? rawJson;

  /// When this entry was fetched. Combined with the TTL to decide staleness.
  final DateTime fetchedAt;
  const OffProductCacheData({
    required this.barcode,
    required this.name,
    this.brand,
    this.offCategoryTag,
    this.quantity,
    this.imageUrl,
    this.rawJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['barcode'] = Variable<String>(barcode);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || brand != null) {
      map['brand'] = Variable<String>(brand);
    }
    if (!nullToAbsent || offCategoryTag != null) {
      map['off_category_tag'] = Variable<String>(offCategoryTag);
    }
    if (!nullToAbsent || quantity != null) {
      map['quantity'] = Variable<String>(quantity);
    }
    if (!nullToAbsent || imageUrl != null) {
      map['image_url'] = Variable<String>(imageUrl);
    }
    if (!nullToAbsent || rawJson != null) {
      map['raw_json'] = Variable<String>(rawJson);
    }
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  OffProductCacheCompanion toCompanion(bool nullToAbsent) {
    return OffProductCacheCompanion(
      barcode: Value(barcode),
      name: Value(name),
      brand: brand == null && nullToAbsent
          ? const Value.absent()
          : Value(brand),
      offCategoryTag: offCategoryTag == null && nullToAbsent
          ? const Value.absent()
          : Value(offCategoryTag),
      quantity: quantity == null && nullToAbsent
          ? const Value.absent()
          : Value(quantity),
      imageUrl: imageUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(imageUrl),
      rawJson: rawJson == null && nullToAbsent
          ? const Value.absent()
          : Value(rawJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory OffProductCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OffProductCacheData(
      barcode: serializer.fromJson<String>(json['barcode']),
      name: serializer.fromJson<String>(json['name']),
      brand: serializer.fromJson<String?>(json['brand']),
      offCategoryTag: serializer.fromJson<String?>(json['offCategoryTag']),
      quantity: serializer.fromJson<String?>(json['quantity']),
      imageUrl: serializer.fromJson<String?>(json['imageUrl']),
      rawJson: serializer.fromJson<String?>(json['rawJson']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'barcode': serializer.toJson<String>(barcode),
      'name': serializer.toJson<String>(name),
      'brand': serializer.toJson<String?>(brand),
      'offCategoryTag': serializer.toJson<String?>(offCategoryTag),
      'quantity': serializer.toJson<String?>(quantity),
      'imageUrl': serializer.toJson<String?>(imageUrl),
      'rawJson': serializer.toJson<String?>(rawJson),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  OffProductCacheData copyWith({
    String? barcode,
    String? name,
    Value<String?> brand = const Value.absent(),
    Value<String?> offCategoryTag = const Value.absent(),
    Value<String?> quantity = const Value.absent(),
    Value<String?> imageUrl = const Value.absent(),
    Value<String?> rawJson = const Value.absent(),
    DateTime? fetchedAt,
  }) => OffProductCacheData(
    barcode: barcode ?? this.barcode,
    name: name ?? this.name,
    brand: brand.present ? brand.value : this.brand,
    offCategoryTag: offCategoryTag.present
        ? offCategoryTag.value
        : this.offCategoryTag,
    quantity: quantity.present ? quantity.value : this.quantity,
    imageUrl: imageUrl.present ? imageUrl.value : this.imageUrl,
    rawJson: rawJson.present ? rawJson.value : this.rawJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  OffProductCacheData copyWithCompanion(OffProductCacheCompanion data) {
    return OffProductCacheData(
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      name: data.name.present ? data.name.value : this.name,
      brand: data.brand.present ? data.brand.value : this.brand,
      offCategoryTag: data.offCategoryTag.present
          ? data.offCategoryTag.value
          : this.offCategoryTag,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      imageUrl: data.imageUrl.present ? data.imageUrl.value : this.imageUrl,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OffProductCacheData(')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('offCategoryTag: $offCategoryTag, ')
          ..write('quantity: $quantity, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('rawJson: $rawJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    barcode,
    name,
    brand,
    offCategoryTag,
    quantity,
    imageUrl,
    rawJson,
    fetchedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OffProductCacheData &&
          other.barcode == this.barcode &&
          other.name == this.name &&
          other.brand == this.brand &&
          other.offCategoryTag == this.offCategoryTag &&
          other.quantity == this.quantity &&
          other.imageUrl == this.imageUrl &&
          other.rawJson == this.rawJson &&
          other.fetchedAt == this.fetchedAt);
}

class OffProductCacheCompanion extends UpdateCompanion<OffProductCacheData> {
  final Value<String> barcode;
  final Value<String> name;
  final Value<String?> brand;
  final Value<String?> offCategoryTag;
  final Value<String?> quantity;
  final Value<String?> imageUrl;
  final Value<String?> rawJson;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const OffProductCacheCompanion({
    this.barcode = const Value.absent(),
    this.name = const Value.absent(),
    this.brand = const Value.absent(),
    this.offCategoryTag = const Value.absent(),
    this.quantity = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OffProductCacheCompanion.insert({
    required String barcode,
    required String name,
    this.brand = const Value.absent(),
    this.offCategoryTag = const Value.absent(),
    this.quantity = const Value.absent(),
    this.imageUrl = const Value.absent(),
    this.rawJson = const Value.absent(),
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : barcode = Value(barcode),
       name = Value(name),
       fetchedAt = Value(fetchedAt);
  static Insertable<OffProductCacheData> custom({
    Expression<String>? barcode,
    Expression<String>? name,
    Expression<String>? brand,
    Expression<String>? offCategoryTag,
    Expression<String>? quantity,
    Expression<String>? imageUrl,
    Expression<String>? rawJson,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (barcode != null) 'barcode': barcode,
      if (name != null) 'name': name,
      if (brand != null) 'brand': brand,
      if (offCategoryTag != null) 'off_category_tag': offCategoryTag,
      if (quantity != null) 'quantity': quantity,
      if (imageUrl != null) 'image_url': imageUrl,
      if (rawJson != null) 'raw_json': rawJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OffProductCacheCompanion copyWith({
    Value<String>? barcode,
    Value<String>? name,
    Value<String?>? brand,
    Value<String?>? offCategoryTag,
    Value<String?>? quantity,
    Value<String?>? imageUrl,
    Value<String?>? rawJson,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return OffProductCacheCompanion(
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      offCategoryTag: offCategoryTag ?? this.offCategoryTag,
      quantity: quantity ?? this.quantity,
      imageUrl: imageUrl ?? this.imageUrl,
      rawJson: rawJson ?? this.rawJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (brand.present) {
      map['brand'] = Variable<String>(brand.value);
    }
    if (offCategoryTag.present) {
      map['off_category_tag'] = Variable<String>(offCategoryTag.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<String>(quantity.value);
    }
    if (imageUrl.present) {
      map['image_url'] = Variable<String>(imageUrl.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OffProductCacheCompanion(')
          ..write('barcode: $barcode, ')
          ..write('name: $name, ')
          ..write('brand: $brand, ')
          ..write('offCategoryTag: $offCategoryTag, ')
          ..write('quantity: $quantity, ')
          ..write('imageUrl: $imageUrl, ')
          ..write('rawJson: $rawJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSetting> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1 CHECK (id = 1)',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _expiringThresholdDaysMeta =
      const VerificationMeta('expiringThresholdDays');
  @override
  late final GeneratedColumn<int> expiringThresholdDays = GeneratedColumn<int>(
    'expiring_threshold_days',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(3),
  );
  static const VerificationMeta _backupFolderUriMeta = const VerificationMeta(
    'backupFolderUri',
  );
  @override
  late final GeneratedColumn<String> backupFolderUri = GeneratedColumn<String>(
    'backup_folder_uri',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _backupFolderNameMeta = const VerificationMeta(
    'backupFolderName',
  );
  @override
  late final GeneratedColumn<String> backupFolderName = GeneratedColumn<String>(
    'backup_folder_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _retainedSnapshotsMeta = const VerificationMeta(
    'retainedSnapshots',
  );
  @override
  late final GeneratedColumn<int> retainedSnapshots = GeneratedColumn<int>(
    'retained_snapshots',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(5),
  );
  static const VerificationMeta _autoBackupMeta = const VerificationMeta(
    'autoBackup',
  );
  @override
  late final GeneratedColumn<bool> autoBackup = GeneratedColumn<bool>(
    'auto_backup',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_backup" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _lastBackupAtMeta = const VerificationMeta(
    'lastBackupAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastBackupAt = GeneratedColumn<DateTime>(
    'last_backup_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _contributeToOffMeta = const VerificationMeta(
    'contributeToOff',
  );
  @override
  late final GeneratedColumn<bool> contributeToOff = GeneratedColumn<bool>(
    'contribute_to_off',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("contribute_to_off" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 64,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _backupDestinationMeta = const VerificationMeta(
    'backupDestination',
  );
  @override
  late final GeneratedColumn<String> backupDestination =
      GeneratedColumn<String>(
        'backup_destination',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _driveBackupFolderIdMeta =
      const VerificationMeta('driveBackupFolderId');
  @override
  late final GeneratedColumn<String> driveBackupFolderId =
      GeneratedColumn<String>(
        'drive_backup_folder_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _googleAccountEmailMeta =
      const VerificationMeta('googleAccountEmail');
  @override
  late final GeneratedColumn<String> googleAccountEmail =
      GeneratedColumn<String>(
        'google_account_email',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    expiringThresholdDays,
    backupFolderUri,
    backupFolderName,
    retainedSnapshots,
    autoBackup,
    lastBackupAt,
    contributeToOff,
    deviceId,
    backupDestination,
    driveBackupFolderId,
    googleAccountEmail,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSetting> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('expiring_threshold_days')) {
      context.handle(
        _expiringThresholdDaysMeta,
        expiringThresholdDays.isAcceptableOrUnknown(
          data['expiring_threshold_days']!,
          _expiringThresholdDaysMeta,
        ),
      );
    }
    if (data.containsKey('backup_folder_uri')) {
      context.handle(
        _backupFolderUriMeta,
        backupFolderUri.isAcceptableOrUnknown(
          data['backup_folder_uri']!,
          _backupFolderUriMeta,
        ),
      );
    }
    if (data.containsKey('backup_folder_name')) {
      context.handle(
        _backupFolderNameMeta,
        backupFolderName.isAcceptableOrUnknown(
          data['backup_folder_name']!,
          _backupFolderNameMeta,
        ),
      );
    }
    if (data.containsKey('retained_snapshots')) {
      context.handle(
        _retainedSnapshotsMeta,
        retainedSnapshots.isAcceptableOrUnknown(
          data['retained_snapshots']!,
          _retainedSnapshotsMeta,
        ),
      );
    }
    if (data.containsKey('auto_backup')) {
      context.handle(
        _autoBackupMeta,
        autoBackup.isAcceptableOrUnknown(data['auto_backup']!, _autoBackupMeta),
      );
    }
    if (data.containsKey('last_backup_at')) {
      context.handle(
        _lastBackupAtMeta,
        lastBackupAt.isAcceptableOrUnknown(
          data['last_backup_at']!,
          _lastBackupAtMeta,
        ),
      );
    }
    if (data.containsKey('contribute_to_off')) {
      context.handle(
        _contributeToOffMeta,
        contributeToOff.isAcceptableOrUnknown(
          data['contribute_to_off']!,
          _contributeToOffMeta,
        ),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('backup_destination')) {
      context.handle(
        _backupDestinationMeta,
        backupDestination.isAcceptableOrUnknown(
          data['backup_destination']!,
          _backupDestinationMeta,
        ),
      );
    }
    if (data.containsKey('drive_backup_folder_id')) {
      context.handle(
        _driveBackupFolderIdMeta,
        driveBackupFolderId.isAcceptableOrUnknown(
          data['drive_backup_folder_id']!,
          _driveBackupFolderIdMeta,
        ),
      );
    }
    if (data.containsKey('google_account_email')) {
      context.handle(
        _googleAccountEmailMeta,
        googleAccountEmail.isAcceptableOrUnknown(
          data['google_account_email']!,
          _googleAccountEmailMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSetting map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSetting(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      expiringThresholdDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}expiring_threshold_days'],
      )!,
      backupFolderUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backup_folder_uri'],
      ),
      backupFolderName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backup_folder_name'],
      ),
      retainedSnapshots: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retained_snapshots'],
      )!,
      autoBackup: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_backup'],
      )!,
      lastBackupAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_backup_at'],
      ),
      contributeToOff: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}contribute_to_off'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      backupDestination: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backup_destination'],
      ),
      driveBackupFolderId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}drive_backup_folder_id'],
      ),
      googleAccountEmail: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}google_account_email'],
      ),
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSetting extends DataClass implements Insertable<AppSetting> {
  /// Primary key, pinned to [singletonId] by a check constraint.
  ///
  /// The constraint is declared as raw SQL rather than via `.check()` because
  /// the Dart DSL cannot reference a column from inside its own definition.
  /// The `DEFAULT` is part of the same custom constraint on purpose: a
  /// `customConstraint()` replaces every drift-generated constraint on the
  /// column, so a separate `withDefault()` would be silently dropped from the
  /// emitted SQL.
  final int id;

  /// Legacy copy of the "expiring" threshold, **not read by the app**.
  ///
  /// The threshold that classifies the inventory, and that Settings edits, is
  /// `status_rules.threshold_days` of the `expiring` rule (read by
  /// `ExpiryStatusService` through `StatusRulesRepository.watchAll`). It stays
  /// per device although `status_rules` is synced: that column is excluded
  /// from the shared file and from the merge (ADR-11, task C3, see
  /// `StatusRulesDao.updateExpiringThreshold`). Kept only because dropping a
  /// column needs a table rebuild that buys nothing.
  final int expiringThresholdDays;

  /// Persisted Storage Access Framework URI of the folder the user picked as
  /// the backup destination, or `null` when no folder has been granted yet.
  ///
  /// This URI — not a filesystem path — is the only durable handle to the
  /// folder: the app has no ambient permission to it, only the persisted grant
  /// taken when the user chose it. Set only while [backupDestination] is
  /// [destinationSaf]; since schema v4 [backupDestination], not this column,
  /// says whether backup is configured.
  final String? backupFolderUri;

  /// Human-readable name of the backup folder, shown in Settings.
  ///
  /// Stored denormalized alongside [backupFolderUri] because resolving a SAF
  /// URI back to a display name requires a platform call that can fail (the
  /// grant may have been revoked, the volume unmounted). Settings must still be
  /// able to tell the user *which* folder they chose, so the name is captured
  /// once, when the folder is picked, and always written together with the URI:
  /// a name without a URI, or a stale name for a new URI, would misinform the
  /// user about where their data is going.
  final String? backupFolderName;

  /// How many backup snapshots to keep in the backup folder.
  ///
  /// **`0` means "keep everything, never delete", not "keep zero".** This
  /// sentinel exists so the column can stay `NOT NULL` with a plain integer
  /// default instead of being nullable with "null means unlimited" semantics —
  /// one fewer nullable field on the pruning path, where a misread `null` would
  /// mean deleting the wrong number of the user's backups. Any pruning code
  /// MUST short-circuit on `0` *before* computing how many snapshots to delete;
  /// reading it as a literal count would erase every snapshot the user has.
  final int retainedSnapshots;

  /// Whether automatic backup is enabled.
  final bool autoBackup;

  /// Timestamp of the last successful backup.
  final DateTime? lastBackupAt;

  /// Whether newly added products may be contributed back to Open Food Facts.
  ///
  /// Defaults to `false`: contributing user data to a public database is
  /// opt-in, never opt-out.
  final bool contributeToOff;

  /// Identifier of this **incarnation** of the database.
  ///
  /// Written into `sourceDeviceId` on every local mutation, and compared with
  /// it by the sync capture triggers (`sync_capture.dart`) to tell local
  /// changes from rows applied by the sync.
  ///
  /// Generated on first database creation and never changed while the
  /// database lives — except by a restore, which starts a new incarnation and
  /// gets a **new** id (ADR-11, D7; see `reinstateDeviceState`): the snapshot
  /// may come from another device still in use, and two devices sharing an id
  /// would produce identical last-writer-wins keys for different contents and
  /// count each other's changes as their own. A new id is always safe (rows
  /// keep the id that wrote them); only reusing one is not. The rest of the
  /// settings row survives the restore unchanged (D7).
  final String deviceId;

  /// Which backup destination is active: [destinationSaf], [destinationDrive],
  /// or `null` when none is configured (ADR-11, D1).
  ///
  /// The single source of truth for "is backup configured", replacing
  /// [backupFolderUri] in that role since schema v4: one destination at a
  /// time, and the columns of the inactive one are always `NULL`. Every
  /// destination column — this one, [backupFolderUri], [backupFolderName],
  /// [driveBackupFolderId] and [googleAccountEmail] — is written by **one**
  /// setter (`AppSettingsDao.setBackupDestination`), for the same reason
  /// `setBackupFolder` wrote URI and name together: the app must never back up
  /// to one place while showing the user another.
  ///
  /// Declared after [deviceId] on purpose, like the other v4 columns: the v3→v4
  /// migration appends them with `ADD COLUMN`, so declaring them last keeps the
  /// column order of a fresh install identical to that of an upgraded one.
  ///
  /// No `CHECK` constraint: the migration is `addColumn` only (ADR-11), and the
  /// DAO setter is the only writer and validates the value.
  final String? backupDestination;

  /// Drive file id of the `Open Fridge Manager/Backup` folder, when
  /// [backupDestination] is [destinationDrive].
  ///
  /// An id, not a path or a name: Drive names are not unique, and the folder is
  /// found again through private `appProperties`, never by name (ADR-11, D1).
  final String? driveBackupFolderId;

  /// Email of the Google account the Drive destination belongs to.
  ///
  /// Display only (ADR-11, D1): authorization lives in the platform, not here,
  /// and nothing decides anything on this value except which folder id is
  /// worth re-validating after a reconnect.
  final String? googleAccountEmail;
  const AppSetting({
    required this.id,
    required this.expiringThresholdDays,
    this.backupFolderUri,
    this.backupFolderName,
    required this.retainedSnapshots,
    required this.autoBackup,
    this.lastBackupAt,
    required this.contributeToOff,
    required this.deviceId,
    this.backupDestination,
    this.driveBackupFolderId,
    this.googleAccountEmail,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['expiring_threshold_days'] = Variable<int>(expiringThresholdDays);
    if (!nullToAbsent || backupFolderUri != null) {
      map['backup_folder_uri'] = Variable<String>(backupFolderUri);
    }
    if (!nullToAbsent || backupFolderName != null) {
      map['backup_folder_name'] = Variable<String>(backupFolderName);
    }
    map['retained_snapshots'] = Variable<int>(retainedSnapshots);
    map['auto_backup'] = Variable<bool>(autoBackup);
    if (!nullToAbsent || lastBackupAt != null) {
      map['last_backup_at'] = Variable<DateTime>(lastBackupAt);
    }
    map['contribute_to_off'] = Variable<bool>(contributeToOff);
    map['device_id'] = Variable<String>(deviceId);
    if (!nullToAbsent || backupDestination != null) {
      map['backup_destination'] = Variable<String>(backupDestination);
    }
    if (!nullToAbsent || driveBackupFolderId != null) {
      map['drive_backup_folder_id'] = Variable<String>(driveBackupFolderId);
    }
    if (!nullToAbsent || googleAccountEmail != null) {
      map['google_account_email'] = Variable<String>(googleAccountEmail);
    }
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      expiringThresholdDays: Value(expiringThresholdDays),
      backupFolderUri: backupFolderUri == null && nullToAbsent
          ? const Value.absent()
          : Value(backupFolderUri),
      backupFolderName: backupFolderName == null && nullToAbsent
          ? const Value.absent()
          : Value(backupFolderName),
      retainedSnapshots: Value(retainedSnapshots),
      autoBackup: Value(autoBackup),
      lastBackupAt: lastBackupAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastBackupAt),
      contributeToOff: Value(contributeToOff),
      deviceId: Value(deviceId),
      backupDestination: backupDestination == null && nullToAbsent
          ? const Value.absent()
          : Value(backupDestination),
      driveBackupFolderId: driveBackupFolderId == null && nullToAbsent
          ? const Value.absent()
          : Value(driveBackupFolderId),
      googleAccountEmail: googleAccountEmail == null && nullToAbsent
          ? const Value.absent()
          : Value(googleAccountEmail),
    );
  }

  factory AppSetting.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSetting(
      id: serializer.fromJson<int>(json['id']),
      expiringThresholdDays: serializer.fromJson<int>(
        json['expiringThresholdDays'],
      ),
      backupFolderUri: serializer.fromJson<String?>(json['backupFolderUri']),
      backupFolderName: serializer.fromJson<String?>(json['backupFolderName']),
      retainedSnapshots: serializer.fromJson<int>(json['retainedSnapshots']),
      autoBackup: serializer.fromJson<bool>(json['autoBackup']),
      lastBackupAt: serializer.fromJson<DateTime?>(json['lastBackupAt']),
      contributeToOff: serializer.fromJson<bool>(json['contributeToOff']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      backupDestination: serializer.fromJson<String?>(
        json['backupDestination'],
      ),
      driveBackupFolderId: serializer.fromJson<String?>(
        json['driveBackupFolderId'],
      ),
      googleAccountEmail: serializer.fromJson<String?>(
        json['googleAccountEmail'],
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'expiringThresholdDays': serializer.toJson<int>(expiringThresholdDays),
      'backupFolderUri': serializer.toJson<String?>(backupFolderUri),
      'backupFolderName': serializer.toJson<String?>(backupFolderName),
      'retainedSnapshots': serializer.toJson<int>(retainedSnapshots),
      'autoBackup': serializer.toJson<bool>(autoBackup),
      'lastBackupAt': serializer.toJson<DateTime?>(lastBackupAt),
      'contributeToOff': serializer.toJson<bool>(contributeToOff),
      'deviceId': serializer.toJson<String>(deviceId),
      'backupDestination': serializer.toJson<String?>(backupDestination),
      'driveBackupFolderId': serializer.toJson<String?>(driveBackupFolderId),
      'googleAccountEmail': serializer.toJson<String?>(googleAccountEmail),
    };
  }

  AppSetting copyWith({
    int? id,
    int? expiringThresholdDays,
    Value<String?> backupFolderUri = const Value.absent(),
    Value<String?> backupFolderName = const Value.absent(),
    int? retainedSnapshots,
    bool? autoBackup,
    Value<DateTime?> lastBackupAt = const Value.absent(),
    bool? contributeToOff,
    String? deviceId,
    Value<String?> backupDestination = const Value.absent(),
    Value<String?> driveBackupFolderId = const Value.absent(),
    Value<String?> googleAccountEmail = const Value.absent(),
  }) => AppSetting(
    id: id ?? this.id,
    expiringThresholdDays: expiringThresholdDays ?? this.expiringThresholdDays,
    backupFolderUri: backupFolderUri.present
        ? backupFolderUri.value
        : this.backupFolderUri,
    backupFolderName: backupFolderName.present
        ? backupFolderName.value
        : this.backupFolderName,
    retainedSnapshots: retainedSnapshots ?? this.retainedSnapshots,
    autoBackup: autoBackup ?? this.autoBackup,
    lastBackupAt: lastBackupAt.present ? lastBackupAt.value : this.lastBackupAt,
    contributeToOff: contributeToOff ?? this.contributeToOff,
    deviceId: deviceId ?? this.deviceId,
    backupDestination: backupDestination.present
        ? backupDestination.value
        : this.backupDestination,
    driveBackupFolderId: driveBackupFolderId.present
        ? driveBackupFolderId.value
        : this.driveBackupFolderId,
    googleAccountEmail: googleAccountEmail.present
        ? googleAccountEmail.value
        : this.googleAccountEmail,
  );
  AppSetting copyWithCompanion(AppSettingsCompanion data) {
    return AppSetting(
      id: data.id.present ? data.id.value : this.id,
      expiringThresholdDays: data.expiringThresholdDays.present
          ? data.expiringThresholdDays.value
          : this.expiringThresholdDays,
      backupFolderUri: data.backupFolderUri.present
          ? data.backupFolderUri.value
          : this.backupFolderUri,
      backupFolderName: data.backupFolderName.present
          ? data.backupFolderName.value
          : this.backupFolderName,
      retainedSnapshots: data.retainedSnapshots.present
          ? data.retainedSnapshots.value
          : this.retainedSnapshots,
      autoBackup: data.autoBackup.present
          ? data.autoBackup.value
          : this.autoBackup,
      lastBackupAt: data.lastBackupAt.present
          ? data.lastBackupAt.value
          : this.lastBackupAt,
      contributeToOff: data.contributeToOff.present
          ? data.contributeToOff.value
          : this.contributeToOff,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      backupDestination: data.backupDestination.present
          ? data.backupDestination.value
          : this.backupDestination,
      driveBackupFolderId: data.driveBackupFolderId.present
          ? data.driveBackupFolderId.value
          : this.driveBackupFolderId,
      googleAccountEmail: data.googleAccountEmail.present
          ? data.googleAccountEmail.value
          : this.googleAccountEmail,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSetting(')
          ..write('id: $id, ')
          ..write('expiringThresholdDays: $expiringThresholdDays, ')
          ..write('backupFolderUri: $backupFolderUri, ')
          ..write('backupFolderName: $backupFolderName, ')
          ..write('retainedSnapshots: $retainedSnapshots, ')
          ..write('autoBackup: $autoBackup, ')
          ..write('lastBackupAt: $lastBackupAt, ')
          ..write('contributeToOff: $contributeToOff, ')
          ..write('deviceId: $deviceId, ')
          ..write('backupDestination: $backupDestination, ')
          ..write('driveBackupFolderId: $driveBackupFolderId, ')
          ..write('googleAccountEmail: $googleAccountEmail')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    expiringThresholdDays,
    backupFolderUri,
    backupFolderName,
    retainedSnapshots,
    autoBackup,
    lastBackupAt,
    contributeToOff,
    deviceId,
    backupDestination,
    driveBackupFolderId,
    googleAccountEmail,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSetting &&
          other.id == this.id &&
          other.expiringThresholdDays == this.expiringThresholdDays &&
          other.backupFolderUri == this.backupFolderUri &&
          other.backupFolderName == this.backupFolderName &&
          other.retainedSnapshots == this.retainedSnapshots &&
          other.autoBackup == this.autoBackup &&
          other.lastBackupAt == this.lastBackupAt &&
          other.contributeToOff == this.contributeToOff &&
          other.deviceId == this.deviceId &&
          other.backupDestination == this.backupDestination &&
          other.driveBackupFolderId == this.driveBackupFolderId &&
          other.googleAccountEmail == this.googleAccountEmail);
}

class AppSettingsCompanion extends UpdateCompanion<AppSetting> {
  final Value<int> id;
  final Value<int> expiringThresholdDays;
  final Value<String?> backupFolderUri;
  final Value<String?> backupFolderName;
  final Value<int> retainedSnapshots;
  final Value<bool> autoBackup;
  final Value<DateTime?> lastBackupAt;
  final Value<bool> contributeToOff;
  final Value<String> deviceId;
  final Value<String?> backupDestination;
  final Value<String?> driveBackupFolderId;
  final Value<String?> googleAccountEmail;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.expiringThresholdDays = const Value.absent(),
    this.backupFolderUri = const Value.absent(),
    this.backupFolderName = const Value.absent(),
    this.retainedSnapshots = const Value.absent(),
    this.autoBackup = const Value.absent(),
    this.lastBackupAt = const Value.absent(),
    this.contributeToOff = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.backupDestination = const Value.absent(),
    this.driveBackupFolderId = const Value.absent(),
    this.googleAccountEmail = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.expiringThresholdDays = const Value.absent(),
    this.backupFolderUri = const Value.absent(),
    this.backupFolderName = const Value.absent(),
    this.retainedSnapshots = const Value.absent(),
    this.autoBackup = const Value.absent(),
    this.lastBackupAt = const Value.absent(),
    this.contributeToOff = const Value.absent(),
    required String deviceId,
    this.backupDestination = const Value.absent(),
    this.driveBackupFolderId = const Value.absent(),
    this.googleAccountEmail = const Value.absent(),
  }) : deviceId = Value(deviceId);
  static Insertable<AppSetting> custom({
    Expression<int>? id,
    Expression<int>? expiringThresholdDays,
    Expression<String>? backupFolderUri,
    Expression<String>? backupFolderName,
    Expression<int>? retainedSnapshots,
    Expression<bool>? autoBackup,
    Expression<DateTime>? lastBackupAt,
    Expression<bool>? contributeToOff,
    Expression<String>? deviceId,
    Expression<String>? backupDestination,
    Expression<String>? driveBackupFolderId,
    Expression<String>? googleAccountEmail,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (expiringThresholdDays != null)
        'expiring_threshold_days': expiringThresholdDays,
      if (backupFolderUri != null) 'backup_folder_uri': backupFolderUri,
      if (backupFolderName != null) 'backup_folder_name': backupFolderName,
      if (retainedSnapshots != null) 'retained_snapshots': retainedSnapshots,
      if (autoBackup != null) 'auto_backup': autoBackup,
      if (lastBackupAt != null) 'last_backup_at': lastBackupAt,
      if (contributeToOff != null) 'contribute_to_off': contributeToOff,
      if (deviceId != null) 'device_id': deviceId,
      if (backupDestination != null) 'backup_destination': backupDestination,
      if (driveBackupFolderId != null)
        'drive_backup_folder_id': driveBackupFolderId,
      if (googleAccountEmail != null)
        'google_account_email': googleAccountEmail,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<int>? expiringThresholdDays,
    Value<String?>? backupFolderUri,
    Value<String?>? backupFolderName,
    Value<int>? retainedSnapshots,
    Value<bool>? autoBackup,
    Value<DateTime?>? lastBackupAt,
    Value<bool>? contributeToOff,
    Value<String>? deviceId,
    Value<String?>? backupDestination,
    Value<String?>? driveBackupFolderId,
    Value<String?>? googleAccountEmail,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      expiringThresholdDays:
          expiringThresholdDays ?? this.expiringThresholdDays,
      backupFolderUri: backupFolderUri ?? this.backupFolderUri,
      backupFolderName: backupFolderName ?? this.backupFolderName,
      retainedSnapshots: retainedSnapshots ?? this.retainedSnapshots,
      autoBackup: autoBackup ?? this.autoBackup,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      contributeToOff: contributeToOff ?? this.contributeToOff,
      deviceId: deviceId ?? this.deviceId,
      backupDestination: backupDestination ?? this.backupDestination,
      driveBackupFolderId: driveBackupFolderId ?? this.driveBackupFolderId,
      googleAccountEmail: googleAccountEmail ?? this.googleAccountEmail,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (expiringThresholdDays.present) {
      map['expiring_threshold_days'] = Variable<int>(
        expiringThresholdDays.value,
      );
    }
    if (backupFolderUri.present) {
      map['backup_folder_uri'] = Variable<String>(backupFolderUri.value);
    }
    if (backupFolderName.present) {
      map['backup_folder_name'] = Variable<String>(backupFolderName.value);
    }
    if (retainedSnapshots.present) {
      map['retained_snapshots'] = Variable<int>(retainedSnapshots.value);
    }
    if (autoBackup.present) {
      map['auto_backup'] = Variable<bool>(autoBackup.value);
    }
    if (lastBackupAt.present) {
      map['last_backup_at'] = Variable<DateTime>(lastBackupAt.value);
    }
    if (contributeToOff.present) {
      map['contribute_to_off'] = Variable<bool>(contributeToOff.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (backupDestination.present) {
      map['backup_destination'] = Variable<String>(backupDestination.value);
    }
    if (driveBackupFolderId.present) {
      map['drive_backup_folder_id'] = Variable<String>(
        driveBackupFolderId.value,
      );
    }
    if (googleAccountEmail.present) {
      map['google_account_email'] = Variable<String>(googleAccountEmail.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('expiringThresholdDays: $expiringThresholdDays, ')
          ..write('backupFolderUri: $backupFolderUri, ')
          ..write('backupFolderName: $backupFolderName, ')
          ..write('retainedSnapshots: $retainedSnapshots, ')
          ..write('autoBackup: $autoBackup, ')
          ..write('lastBackupAt: $lastBackupAt, ')
          ..write('contributeToOff: $contributeToOff, ')
          ..write('deviceId: $deviceId, ')
          ..write('backupDestination: $backupDestination, ')
          ..write('driveBackupFolderId: $driveBackupFolderId, ')
          ..write('googleAccountEmail: $googleAccountEmail')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NOT NULL DEFAULT 1 CHECK (id = 1)',
    defaultValue: const CustomExpression('1'),
  );
  static const VerificationMeta _localChangeSeqMeta = const VerificationMeta(
    'localChangeSeq',
  );
  @override
  late final GeneratedColumn<int> localChangeSeq = GeneratedColumn<int>(
    'local_change_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lastSyncedSeqMeta = const VerificationMeta(
    'lastSyncedSeq',
  );
  @override
  late final GeneratedColumn<int> lastSyncedSeq = GeneratedColumn<int>(
    'last_synced_seq',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(-1),
  );
  static const VerificationMeta _lastSeenVersionMeta = const VerificationMeta(
    'lastSeenVersion',
  );
  @override
  late final GeneratedColumn<String> lastSeenVersion = GeneratedColumn<String>(
    'last_seen_version',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pantryFileIdMeta = const VerificationMeta(
    'pantryFileId',
  );
  @override
  late final GeneratedColumn<String> pantryFileId = GeneratedColumn<String>(
    'pantry_file_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pantryIdMeta = const VerificationMeta(
    'pantryId',
  );
  @override
  late final GeneratedColumn<String> pantryId = GeneratedColumn<String>(
    'pantry_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncAtMeta = const VerificationMeta(
    'lastSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncAt = GeneratedColumn<DateTime>(
    'last_sync_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastFullSyncAtMeta = const VerificationMeta(
    'lastFullSyncAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastFullSyncAt =
      GeneratedColumn<DateTime>(
        'last_full_sync_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    localChangeSeq,
    lastSyncedSeq,
    lastSeenVersion,
    pantryFileId,
    pantryId,
    lastSyncAt,
    lastFullSyncAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('local_change_seq')) {
      context.handle(
        _localChangeSeqMeta,
        localChangeSeq.isAcceptableOrUnknown(
          data['local_change_seq']!,
          _localChangeSeqMeta,
        ),
      );
    }
    if (data.containsKey('last_synced_seq')) {
      context.handle(
        _lastSyncedSeqMeta,
        lastSyncedSeq.isAcceptableOrUnknown(
          data['last_synced_seq']!,
          _lastSyncedSeqMeta,
        ),
      );
    }
    if (data.containsKey('last_seen_version')) {
      context.handle(
        _lastSeenVersionMeta,
        lastSeenVersion.isAcceptableOrUnknown(
          data['last_seen_version']!,
          _lastSeenVersionMeta,
        ),
      );
    }
    if (data.containsKey('pantry_file_id')) {
      context.handle(
        _pantryFileIdMeta,
        pantryFileId.isAcceptableOrUnknown(
          data['pantry_file_id']!,
          _pantryFileIdMeta,
        ),
      );
    }
    if (data.containsKey('pantry_id')) {
      context.handle(
        _pantryIdMeta,
        pantryId.isAcceptableOrUnknown(data['pantry_id']!, _pantryIdMeta),
      );
    }
    if (data.containsKey('last_sync_at')) {
      context.handle(
        _lastSyncAtMeta,
        lastSyncAt.isAcceptableOrUnknown(
          data['last_sync_at']!,
          _lastSyncAtMeta,
        ),
      );
    }
    if (data.containsKey('last_full_sync_at')) {
      context.handle(
        _lastFullSyncAtMeta,
        lastFullSyncAt.isAcceptableOrUnknown(
          data['last_full_sync_at']!,
          _lastFullSyncAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      localChangeSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}local_change_seq'],
      )!,
      lastSyncedSeq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_synced_seq'],
      )!,
      lastSeenVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_seen_version'],
      ),
      pantryFileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pantry_file_id'],
      ),
      pantryId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pantry_id'],
      ),
      lastSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_sync_at'],
      ),
      lastFullSyncAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_full_sync_at'],
      ),
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateRow extends DataClass implements Insertable<SyncStateRow> {
  /// Primary key, pinned to [singletonId] by a check constraint (same pattern
  /// and same reason as `AppSettings.id`).
  final int id;

  /// Number of local writes captured by the sync triggers. Only grows.
  final int localChangeSeq;

  /// [localChangeSeq] as read by the last cycle that completed, or
  /// [neverSynced].
  ///
  /// The default is spelled as a literal because drift copies the expression
  /// into generated code, where [neverSynced] is not in scope.
  final int lastSyncedSeq;

  /// Transport version of the shared file as last read or written by a
  /// completed cycle, or `null` when unknown. Opaque: only compared for
  /// equality (Drive's `File.version` is an int64 serialized as a string).
  final String? lastSeenVersion;

  /// Transport id of the shared pantry file, or `null` when this device is
  /// not a member of a pantry. Written together with [pantryId], always.
  final String? pantryFileId;

  /// The `pantryId` the shared file must declare, or `null` when not a
  /// member. A file with another id is refused (ADR-11, D3 step 4).
  final String? pantryId;

  /// When the last cycle completed successfully, for the UI.
  final DateTime? lastSyncAt;

  /// When the last *complete* cycle (download and compare) completed. A
  /// complete cycle is forced at least once a day (ADR-11, D4.3), so a change
  /// the counters missed is delayed, never lost.
  final DateTime? lastFullSyncAt;
  const SyncStateRow({
    required this.id,
    required this.localChangeSeq,
    required this.lastSyncedSeq,
    this.lastSeenVersion,
    this.pantryFileId,
    this.pantryId,
    this.lastSyncAt,
    this.lastFullSyncAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['local_change_seq'] = Variable<int>(localChangeSeq);
    map['last_synced_seq'] = Variable<int>(lastSyncedSeq);
    if (!nullToAbsent || lastSeenVersion != null) {
      map['last_seen_version'] = Variable<String>(lastSeenVersion);
    }
    if (!nullToAbsent || pantryFileId != null) {
      map['pantry_file_id'] = Variable<String>(pantryFileId);
    }
    if (!nullToAbsent || pantryId != null) {
      map['pantry_id'] = Variable<String>(pantryId);
    }
    if (!nullToAbsent || lastSyncAt != null) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt);
    }
    if (!nullToAbsent || lastFullSyncAt != null) {
      map['last_full_sync_at'] = Variable<DateTime>(lastFullSyncAt);
    }
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(
      id: Value(id),
      localChangeSeq: Value(localChangeSeq),
      lastSyncedSeq: Value(lastSyncedSeq),
      lastSeenVersion: lastSeenVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSeenVersion),
      pantryFileId: pantryFileId == null && nullToAbsent
          ? const Value.absent()
          : Value(pantryFileId),
      pantryId: pantryId == null && nullToAbsent
          ? const Value.absent()
          : Value(pantryId),
      lastSyncAt: lastSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncAt),
      lastFullSyncAt: lastFullSyncAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastFullSyncAt),
    );
  }

  factory SyncStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateRow(
      id: serializer.fromJson<int>(json['id']),
      localChangeSeq: serializer.fromJson<int>(json['localChangeSeq']),
      lastSyncedSeq: serializer.fromJson<int>(json['lastSyncedSeq']),
      lastSeenVersion: serializer.fromJson<String?>(json['lastSeenVersion']),
      pantryFileId: serializer.fromJson<String?>(json['pantryFileId']),
      pantryId: serializer.fromJson<String?>(json['pantryId']),
      lastSyncAt: serializer.fromJson<DateTime?>(json['lastSyncAt']),
      lastFullSyncAt: serializer.fromJson<DateTime?>(json['lastFullSyncAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'localChangeSeq': serializer.toJson<int>(localChangeSeq),
      'lastSyncedSeq': serializer.toJson<int>(lastSyncedSeq),
      'lastSeenVersion': serializer.toJson<String?>(lastSeenVersion),
      'pantryFileId': serializer.toJson<String?>(pantryFileId),
      'pantryId': serializer.toJson<String?>(pantryId),
      'lastSyncAt': serializer.toJson<DateTime?>(lastSyncAt),
      'lastFullSyncAt': serializer.toJson<DateTime?>(lastFullSyncAt),
    };
  }

  SyncStateRow copyWith({
    int? id,
    int? localChangeSeq,
    int? lastSyncedSeq,
    Value<String?> lastSeenVersion = const Value.absent(),
    Value<String?> pantryFileId = const Value.absent(),
    Value<String?> pantryId = const Value.absent(),
    Value<DateTime?> lastSyncAt = const Value.absent(),
    Value<DateTime?> lastFullSyncAt = const Value.absent(),
  }) => SyncStateRow(
    id: id ?? this.id,
    localChangeSeq: localChangeSeq ?? this.localChangeSeq,
    lastSyncedSeq: lastSyncedSeq ?? this.lastSyncedSeq,
    lastSeenVersion: lastSeenVersion.present
        ? lastSeenVersion.value
        : this.lastSeenVersion,
    pantryFileId: pantryFileId.present ? pantryFileId.value : this.pantryFileId,
    pantryId: pantryId.present ? pantryId.value : this.pantryId,
    lastSyncAt: lastSyncAt.present ? lastSyncAt.value : this.lastSyncAt,
    lastFullSyncAt: lastFullSyncAt.present
        ? lastFullSyncAt.value
        : this.lastFullSyncAt,
  );
  SyncStateRow copyWithCompanion(SyncStateCompanion data) {
    return SyncStateRow(
      id: data.id.present ? data.id.value : this.id,
      localChangeSeq: data.localChangeSeq.present
          ? data.localChangeSeq.value
          : this.localChangeSeq,
      lastSyncedSeq: data.lastSyncedSeq.present
          ? data.lastSyncedSeq.value
          : this.lastSyncedSeq,
      lastSeenVersion: data.lastSeenVersion.present
          ? data.lastSeenVersion.value
          : this.lastSeenVersion,
      pantryFileId: data.pantryFileId.present
          ? data.pantryFileId.value
          : this.pantryFileId,
      pantryId: data.pantryId.present ? data.pantryId.value : this.pantryId,
      lastSyncAt: data.lastSyncAt.present
          ? data.lastSyncAt.value
          : this.lastSyncAt,
      lastFullSyncAt: data.lastFullSyncAt.present
          ? data.lastFullSyncAt.value
          : this.lastFullSyncAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateRow(')
          ..write('id: $id, ')
          ..write('localChangeSeq: $localChangeSeq, ')
          ..write('lastSyncedSeq: $lastSyncedSeq, ')
          ..write('lastSeenVersion: $lastSeenVersion, ')
          ..write('pantryFileId: $pantryFileId, ')
          ..write('pantryId: $pantryId, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('lastFullSyncAt: $lastFullSyncAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    localChangeSeq,
    lastSyncedSeq,
    lastSeenVersion,
    pantryFileId,
    pantryId,
    lastSyncAt,
    lastFullSyncAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateRow &&
          other.id == this.id &&
          other.localChangeSeq == this.localChangeSeq &&
          other.lastSyncedSeq == this.lastSyncedSeq &&
          other.lastSeenVersion == this.lastSeenVersion &&
          other.pantryFileId == this.pantryFileId &&
          other.pantryId == this.pantryId &&
          other.lastSyncAt == this.lastSyncAt &&
          other.lastFullSyncAt == this.lastFullSyncAt);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateRow> {
  final Value<int> id;
  final Value<int> localChangeSeq;
  final Value<int> lastSyncedSeq;
  final Value<String?> lastSeenVersion;
  final Value<String?> pantryFileId;
  final Value<String?> pantryId;
  final Value<DateTime?> lastSyncAt;
  final Value<DateTime?> lastFullSyncAt;
  const SyncStateCompanion({
    this.id = const Value.absent(),
    this.localChangeSeq = const Value.absent(),
    this.lastSyncedSeq = const Value.absent(),
    this.lastSeenVersion = const Value.absent(),
    this.pantryFileId = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.lastFullSyncAt = const Value.absent(),
  });
  SyncStateCompanion.insert({
    this.id = const Value.absent(),
    this.localChangeSeq = const Value.absent(),
    this.lastSyncedSeq = const Value.absent(),
    this.lastSeenVersion = const Value.absent(),
    this.pantryFileId = const Value.absent(),
    this.pantryId = const Value.absent(),
    this.lastSyncAt = const Value.absent(),
    this.lastFullSyncAt = const Value.absent(),
  });
  static Insertable<SyncStateRow> custom({
    Expression<int>? id,
    Expression<int>? localChangeSeq,
    Expression<int>? lastSyncedSeq,
    Expression<String>? lastSeenVersion,
    Expression<String>? pantryFileId,
    Expression<String>? pantryId,
    Expression<DateTime>? lastSyncAt,
    Expression<DateTime>? lastFullSyncAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (localChangeSeq != null) 'local_change_seq': localChangeSeq,
      if (lastSyncedSeq != null) 'last_synced_seq': lastSyncedSeq,
      if (lastSeenVersion != null) 'last_seen_version': lastSeenVersion,
      if (pantryFileId != null) 'pantry_file_id': pantryFileId,
      if (pantryId != null) 'pantry_id': pantryId,
      if (lastSyncAt != null) 'last_sync_at': lastSyncAt,
      if (lastFullSyncAt != null) 'last_full_sync_at': lastFullSyncAt,
    });
  }

  SyncStateCompanion copyWith({
    Value<int>? id,
    Value<int>? localChangeSeq,
    Value<int>? lastSyncedSeq,
    Value<String?>? lastSeenVersion,
    Value<String?>? pantryFileId,
    Value<String?>? pantryId,
    Value<DateTime?>? lastSyncAt,
    Value<DateTime?>? lastFullSyncAt,
  }) {
    return SyncStateCompanion(
      id: id ?? this.id,
      localChangeSeq: localChangeSeq ?? this.localChangeSeq,
      lastSyncedSeq: lastSyncedSeq ?? this.lastSyncedSeq,
      lastSeenVersion: lastSeenVersion ?? this.lastSeenVersion,
      pantryFileId: pantryFileId ?? this.pantryFileId,
      pantryId: pantryId ?? this.pantryId,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastFullSyncAt: lastFullSyncAt ?? this.lastFullSyncAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (localChangeSeq.present) {
      map['local_change_seq'] = Variable<int>(localChangeSeq.value);
    }
    if (lastSyncedSeq.present) {
      map['last_synced_seq'] = Variable<int>(lastSyncedSeq.value);
    }
    if (lastSeenVersion.present) {
      map['last_seen_version'] = Variable<String>(lastSeenVersion.value);
    }
    if (pantryFileId.present) {
      map['pantry_file_id'] = Variable<String>(pantryFileId.value);
    }
    if (pantryId.present) {
      map['pantry_id'] = Variable<String>(pantryId.value);
    }
    if (lastSyncAt.present) {
      map['last_sync_at'] = Variable<DateTime>(lastSyncAt.value);
    }
    if (lastFullSyncAt.present) {
      map['last_full_sync_at'] = Variable<DateTime>(lastFullSyncAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('id: $id, ')
          ..write('localChangeSeq: $localChangeSeq, ')
          ..write('lastSyncedSeq: $lastSyncedSeq, ')
          ..write('lastSeenVersion: $lastSeenVersion, ')
          ..write('pantryFileId: $pantryFileId, ')
          ..write('pantryId: $pantryId, ')
          ..write('lastSyncAt: $lastSyncAt, ')
          ..write('lastFullSyncAt: $lastFullSyncAt')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $LocationsTable locations = $LocationsTable(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $ProductItemsTable productItems = $ProductItemsTable(this);
  late final $StatusRulesTable statusRules = $StatusRulesTable(this);
  late final $OffProductCacheTable offProductCache = $OffProductCacheTable(
    this,
  );
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final Index idxProductItemsExpiry = Index(
    'idx_product_items_expiry',
    'CREATE INDEX idx_product_items_expiry ON product_items (expiry_date) WHERE deleted_at IS NULL',
  );
  late final Index idxProductItemsLocation = Index(
    'idx_product_items_location',
    'CREATE INDEX idx_product_items_location ON product_items (location_id) WHERE deleted_at IS NULL',
  );
  late final Index idxProductItemsCategory = Index(
    'idx_product_items_category',
    'CREATE INDEX idx_product_items_category ON product_items (category_id) WHERE deleted_at IS NULL',
  );
  late final Index idxProductItemsBarcode = Index(
    'idx_product_items_barcode',
    'CREATE INDEX idx_product_items_barcode ON product_items (barcode)',
  );
  late final Index idxProductItemsDeletedAt = Index(
    'idx_product_items_deleted_at',
    'CREATE INDEX idx_product_items_deleted_at ON product_items (deleted_at)',
  );
  late final Index idxLocationsDeletedAt = Index(
    'idx_locations_deleted_at',
    'CREATE INDEX idx_locations_deleted_at ON locations (deleted_at)',
  );
  late final Index idxCategoriesOffTag = Index(
    'idx_categories_off_tag',
    'CREATE INDEX idx_categories_off_tag ON categories (off_tag)',
  );
  late final Index idxCategoriesDeletedAt = Index(
    'idx_categories_deleted_at',
    'CREATE INDEX idx_categories_deleted_at ON categories (deleted_at)',
  );
  late final Index idxStatusRulesDeletedAt = Index(
    'idx_status_rules_deleted_at',
    'CREATE INDEX idx_status_rules_deleted_at ON status_rules (deleted_at)',
  );
  late final Index idxOffCacheFetchedAt = Index(
    'idx_off_cache_fetched_at',
    'CREATE INDEX idx_off_cache_fetched_at ON off_product_cache (fetched_at)',
  );
  late final ProductItemsDao productItemsDao = ProductItemsDao(
    this as AppDatabase,
  );
  late final LocationsDao locationsDao = LocationsDao(this as AppDatabase);
  late final CategoriesDao categoriesDao = CategoriesDao(this as AppDatabase);
  late final StatusRulesDao statusRulesDao = StatusRulesDao(
    this as AppDatabase,
  );
  late final OffProductCacheDao offProductCacheDao = OffProductCacheDao(
    this as AppDatabase,
  );
  late final AppSettingsDao appSettingsDao = AppSettingsDao(
    this as AppDatabase,
  );
  late final SyncStateDao syncStateDao = SyncStateDao(this as AppDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    locations,
    categories,
    productItems,
    statusRules,
    offProductCache,
    appSettings,
    syncState,
    idxProductItemsExpiry,
    idxProductItemsLocation,
    idxProductItemsCategory,
    idxProductItemsBarcode,
    idxProductItemsDeletedAt,
    idxLocationsDeletedAt,
    idxCategoriesOffTag,
    idxCategoriesDeletedAt,
    idxStatusRulesDeletedAt,
    idxOffCacheFetchedAt,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'locations',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('categories', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$LocationsTableCreateCompanionBuilder = LocationsCompanion Function({
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncVersion,
  required String sourceDeviceId,
  required String id,
  required String name,
  Value<String?> colorKey,
  Value<bool> isBuiltIn,
  Value<int> sortOrder,
  Value<int> rowid,
});
typedef $$LocationsTableUpdateCompanionBuilder = LocationsCompanion Function({
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncVersion,
  Value<String> sourceDeviceId,
  Value<String> id,
  Value<String> name,
  Value<String?> colorKey,
  Value<bool> isBuiltIn,
  Value<int> sortOrder,
  Value<int> rowid,
});

final class $$LocationsTableReferences
    extends BaseReferences<_$AppDatabase, $LocationsTable, Location> {
  $$LocationsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CategoriesTable, List<Category>>
  _categoriesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.categories,
    aliasName: 'locations__id__categories__default_location_id',
  );

  $$CategoriesTableProcessedTableManager get categoriesRefs {
    final manager = $$CategoriesTableTableManager($_db, $_db.categories).filter(
      (f) => f.defaultLocationId.id.sqlEquals($_itemColumn<String>('id')!),
    );

    final cache = $_typedResult.readTableOrNull(_categoriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ProductItemsTable, List<ProductItem>>
  _productItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.productItems,
    aliasName: 'locations__id__product_items__location_id',
  );

  $$ProductItemsTableProcessedTableManager get productItemsRefs {
    final manager = $$ProductItemsTableTableManager(
      $_db,
      $_db.productItems,
    ).filter((f) => f.locationId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LocationsTableFilterComposer
    extends Composer<_$AppDatabase, $LocationsTable> {
  $$LocationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> categoriesRefs(
    Expression<bool> Function($$CategoriesTableFilterComposer f) f,
  ) {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.defaultLocationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> productItemsRefs(
    Expression<bool> Function($$ProductItemsTableFilterComposer f) f,
  ) {
    final $$ProductItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.locationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableFilterComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocationsTableOrderingComposer
    extends Composer<_$AppDatabase, $LocationsTable> {
  $$LocationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorKey => $composableBuilder(
    column: $table.colorKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LocationsTableAnnotationComposer
    extends Composer<_$AppDatabase, $LocationsTable> {
  $$LocationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get colorKey =>
      $composableBuilder(column: $table.colorKey, builder: (column) => column);

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  Expression<T> categoriesRefs<T extends Object>(
    Expression<T> Function($$CategoriesTableAnnotationComposer a) f,
  ) {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.defaultLocationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> productItemsRefs<T extends Object>(
    Expression<T> Function($$ProductItemsTableAnnotationComposer a) f,
  ) {
    final $$ProductItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.locationId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LocationsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LocationsTable,
          Location,
          $$LocationsTableFilterComposer,
          $$LocationsTableOrderingComposer,
          $$LocationsTableAnnotationComposer,
          $$LocationsTableCreateCompanionBuilder,
          $$LocationsTableUpdateCompanionBuilder,
          (Location, $$LocationsTableReferences),
          Location,
          PrefetchHooks Function({bool categoriesRefs, bool productItemsRefs})
        > {
  $$LocationsTableTableManager(_$AppDatabase db, $LocationsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                Value<String> sourceDeviceId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> colorKey = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationsCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                name: name,
                colorKey: colorKey,
                isBuiltIn: isBuiltIn,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                required String sourceDeviceId,
                required String id,
                required String name,
                Value<String?> colorKey = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LocationsCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                name: name,
                colorKey: colorKey,
                isBuiltIn: isBuiltIn,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$LocationsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({categoriesRefs = false, productItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (categoriesRefs) db.categories,
                    if (productItemsRefs) db.productItems,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (categoriesRefs)
                        await $_getPrefetchedData<
                          Location,
                          $LocationsTable,
                          Category
                        >(
                          currentTable: table,
                          referencedTable: $$LocationsTableReferences
                              ._categoriesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LocationsTableReferences(
                                db,
                                table,
                                p0,
                              ).categoriesRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.defaultLocationId == item.id,
                              ),
                          typedResults: items,
                        ),
                      if (productItemsRefs)
                        await $_getPrefetchedData<
                          Location,
                          $LocationsTable,
                          ProductItem
                        >(
                          currentTable: table,
                          referencedTable: $$LocationsTableReferences
                              ._productItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LocationsTableReferences(
                                db,
                                table,
                                p0,
                              ).productItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.locationId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LocationsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LocationsTable,
      Location,
      $$LocationsTableFilterComposer,
      $$LocationsTableOrderingComposer,
      $$LocationsTableAnnotationComposer,
      $$LocationsTableCreateCompanionBuilder,
      $$LocationsTableUpdateCompanionBuilder,
      (Location, $$LocationsTableReferences),
      Location,
      PrefetchHooks Function({bool categoriesRefs, bool productItemsRefs})
    >;
typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  required DateTime updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncVersion,
  required String sourceDeviceId,
  required String id,
  required String name,
  Value<String?> offTag,
  Value<bool> isBuiltIn,
  Value<int> sortOrder,
  Value<String?> defaultLocationId,
  Value<int> rowid,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<DateTime> updatedAt,
  Value<DateTime?> deletedAt,
  Value<int> syncVersion,
  Value<String> sourceDeviceId,
  Value<String> id,
  Value<String> name,
  Value<String?> offTag,
  Value<bool> isBuiltIn,
  Value<int> sortOrder,
  Value<String?> defaultLocationId,
  Value<int> rowid,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, Category> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LocationsTable _defaultLocationIdTable(_$AppDatabase db) => db
      .locations
      .createAlias('categories__default_location_id__locations__id');

  $$LocationsTableProcessedTableManager? get defaultLocationId {
    final $_column = $_itemColumn<String>('default_location_id');
    if ($_column == null) return null;
    final manager = $$LocationsTableTableManager(
      $_db,
      $_db.locations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_defaultLocationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ProductItemsTable, List<ProductItem>>
  _productItemsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.productItems,
    aliasName: 'categories__id__product_items__category_id',
  );

  $$ProductItemsTableProcessedTableManager get productItemsRefs {
    final manager = $$ProductItemsTableTableManager(
      $_db,
      $_db.productItems,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_productItemsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offTag => $composableBuilder(
    column: $table.offTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$LocationsTableFilterComposer get defaultLocationId {
    final $$LocationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultLocationId,
      referencedTable: $db.locations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocationsTableFilterComposer(
            $db: $db,
            $table: $db.locations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> productItemsRefs(
    Expression<bool> Function($$ProductItemsTableFilterComposer f) f,
  ) {
    final $$ProductItemsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableFilterComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offTag => $composableBuilder(
    column: $table.offTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$LocationsTableOrderingComposer get defaultLocationId {
    final $$LocationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultLocationId,
      referencedTable: $db.locations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocationsTableOrderingComposer(
            $db: $db,
            $table: $db.locations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get offTag =>
      $composableBuilder(column: $table.offTag, builder: (column) => column);

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$LocationsTableAnnotationComposer get defaultLocationId {
    final $$LocationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.defaultLocationId,
      referencedTable: $db.locations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocationsTableAnnotationComposer(
            $db: $db,
            $table: $db.locations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> productItemsRefs<T extends Object>(
    Expression<T> Function($$ProductItemsTableAnnotationComposer a) f,
  ) {
    final $$ProductItemsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.productItems,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProductItemsTableAnnotationComposer(
            $db: $db,
            $table: $db.productItems,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          Category,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (Category, $$CategoriesTableReferences),
          Category,
          PrefetchHooks Function({
            bool defaultLocationId,
            bool productItemsRefs,
          })
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                Value<String> sourceDeviceId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> offTag = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> defaultLocationId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                name: name,
                offTag: offTag,
                isBuiltIn: isBuiltIn,
                sortOrder: sortOrder,
                defaultLocationId: defaultLocationId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                required String sourceDeviceId,
                required String id,
                required String name,
                Value<String?> offTag = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> defaultLocationId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CategoriesCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                name: name,
                offTag: offTag,
                isBuiltIn: isBuiltIn,
                sortOrder: sortOrder,
                defaultLocationId: defaultLocationId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({defaultLocationId = false, productItemsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (productItemsRefs) db.productItems,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (defaultLocationId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.defaultLocationId,
                            referencedTable: $$CategoriesTableReferences
                                ._defaultLocationIdTable(db),
                            referencedColumn: $$CategoriesTableReferences
                                ._defaultLocationIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (productItemsRefs)
                        await $_getPrefetchedData<
                          Category,
                          $CategoriesTable,
                          ProductItem
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._productItemsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).productItemsRefs,
                          referencedItemsForCurrentItem:
                              (item, referencedItems) => referencedItems.where(
                                (e) => e.categoryId == item.id,
                              ),
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      Category,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (Category, $$CategoriesTableReferences),
      Category,
      PrefetchHooks Function({bool defaultLocationId, bool productItemsRefs})
    >;
typedef $$ProductItemsTableCreateCompanionBuilder =
    ProductItemsCompanion Function({
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> syncVersion,
      required String sourceDeviceId,
      required String id,
      required String name,
      Value<String?> brand,
      Value<String?> barcode,
      required String categoryId,
      required String locationId,
      Value<double> quantity,
      Value<String> unit,
      Value<DateTime?> expiryDate,
      required DateTime addedAt,
      Value<String?> imagePath,
      Value<String?> notes,
      Value<int> rowid,
    });
typedef $$ProductItemsTableUpdateCompanionBuilder =
    ProductItemsCompanion Function({
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> syncVersion,
      Value<String> sourceDeviceId,
      Value<String> id,
      Value<String> name,
      Value<String?> brand,
      Value<String?> barcode,
      Value<String> categoryId,
      Value<String> locationId,
      Value<double> quantity,
      Value<String> unit,
      Value<DateTime?> expiryDate,
      Value<DateTime> addedAt,
      Value<String?> imagePath,
      Value<String?> notes,
      Value<int> rowid,
    });

final class $$ProductItemsTableReferences
    extends BaseReferences<_$AppDatabase, $ProductItemsTable, ProductItem> {
  $$ProductItemsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('product_items__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<String>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $LocationsTable _locationIdTable(_$AppDatabase db) =>
      db.locations.createAlias('product_items__location_id__locations__id');

  $$LocationsTableProcessedTableManager get locationId {
    final $_column = $_itemColumn<String>('location_id')!;

    final manager = $$LocationsTableTableManager(
      $_db,
      $_db.locations,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_locationIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ProductItemsTableFilterComposer
    extends Composer<_$AppDatabase, $ProductItemsTable> {
  $$ProductItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LocationsTableFilterComposer get locationId {
    final $$LocationsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.locationId,
      referencedTable: $db.locations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocationsTableFilterComposer(
            $db: $db,
            $table: $db.locations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $ProductItemsTable> {
  $$ProductItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get addedAt => $composableBuilder(
    column: $table.addedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imagePath => $composableBuilder(
    column: $table.imagePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LocationsTableOrderingComposer get locationId {
    final $$LocationsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.locationId,
      referencedTable: $db.locations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocationsTableOrderingComposer(
            $db: $db,
            $table: $db.locations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ProductItemsTable> {
  $$ProductItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<DateTime> get expiryDate => $composableBuilder(
    column: $table.expiryDate,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<String> get imagePath =>
      $composableBuilder(column: $table.imagePath, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$LocationsTableAnnotationComposer get locationId {
    final $$LocationsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.locationId,
      referencedTable: $db.locations,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LocationsTableAnnotationComposer(
            $db: $db,
            $table: $db.locations,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ProductItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProductItemsTable,
          ProductItem,
          $$ProductItemsTableFilterComposer,
          $$ProductItemsTableOrderingComposer,
          $$ProductItemsTableAnnotationComposer,
          $$ProductItemsTableCreateCompanionBuilder,
          $$ProductItemsTableUpdateCompanionBuilder,
          (ProductItem, $$ProductItemsTableReferences),
          ProductItem,
          PrefetchHooks Function({bool categoryId, bool locationId})
        > {
  $$ProductItemsTableTableManager(_$AppDatabase db, $ProductItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ProductItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ProductItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ProductItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                Value<String> sourceDeviceId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> brand = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                Value<String> categoryId = const Value.absent(),
                Value<String> locationId = const Value.absent(),
                Value<double> quantity = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<DateTime?> expiryDate = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<String?> imagePath = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductItemsCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                name: name,
                brand: brand,
                barcode: barcode,
                categoryId: categoryId,
                locationId: locationId,
                quantity: quantity,
                unit: unit,
                expiryDate: expiryDate,
                addedAt: addedAt,
                imagePath: imagePath,
                notes: notes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                required String sourceDeviceId,
                required String id,
                required String name,
                Value<String?> brand = const Value.absent(),
                Value<String?> barcode = const Value.absent(),
                required String categoryId,
                required String locationId,
                Value<double> quantity = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<DateTime?> expiryDate = const Value.absent(),
                required DateTime addedAt,
                Value<String?> imagePath = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ProductItemsCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                name: name,
                brand: brand,
                barcode: barcode,
                categoryId: categoryId,
                locationId: locationId,
                quantity: quantity,
                unit: unit,
                expiryDate: expiryDate,
                addedAt: addedAt,
                imagePath: imagePath,
                notes: notes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable(table),
                  $$ProductItemsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({categoryId = false, locationId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (categoryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.categoryId,
                        referencedTable: $$ProductItemsTableReferences
                            ._categoryIdTable(db),
                        referencedColumn: $$ProductItemsTableReferences
                            ._categoryIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (locationId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.locationId,
                        referencedTable: $$ProductItemsTableReferences
                            ._locationIdTable(db),
                        referencedColumn: $$ProductItemsTableReferences
                            ._locationIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ProductItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProductItemsTable,
      ProductItem,
      $$ProductItemsTableFilterComposer,
      $$ProductItemsTableOrderingComposer,
      $$ProductItemsTableAnnotationComposer,
      $$ProductItemsTableCreateCompanionBuilder,
      $$ProductItemsTableUpdateCompanionBuilder,
      (ProductItem, $$ProductItemsTableReferences),
      ProductItem,
      PrefetchHooks Function({bool categoryId, bool locationId})
    >;
typedef $$StatusRulesTableCreateCompanionBuilder =
    StatusRulesCompanion Function({
      required DateTime updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> syncVersion,
      required String sourceDeviceId,
      required String id,
      required String statusKey,
      required String name,
      Value<int> thresholdDays,
      Value<bool> isBuiltIn,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$StatusRulesTableUpdateCompanionBuilder =
    StatusRulesCompanion Function({
      Value<DateTime> updatedAt,
      Value<DateTime?> deletedAt,
      Value<int> syncVersion,
      Value<String> sourceDeviceId,
      Value<String> id,
      Value<String> statusKey,
      Value<String> name,
      Value<int> thresholdDays,
      Value<bool> isBuiltIn,
      Value<int> sortOrder,
      Value<int> rowid,
    });

class $$StatusRulesTableFilterComposer
    extends Composer<_$AppDatabase, $StatusRulesTable> {
  $$StatusRulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get statusKey => $composableBuilder(
    column: $table.statusKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get thresholdDays => $composableBuilder(
    column: $table.thresholdDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StatusRulesTableOrderingComposer
    extends Composer<_$AppDatabase, $StatusRulesTable> {
  $$StatusRulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusKey => $composableBuilder(
    column: $table.statusKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get thresholdDays => $composableBuilder(
    column: $table.thresholdDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isBuiltIn => $composableBuilder(
    column: $table.isBuiltIn,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StatusRulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $StatusRulesTable> {
  $$StatusRulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<int> get syncVersion => $composableBuilder(
    column: $table.syncVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sourceDeviceId => $composableBuilder(
    column: $table.sourceDeviceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get statusKey =>
      $composableBuilder(column: $table.statusKey, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get thresholdDays => $composableBuilder(
    column: $table.thresholdDays,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isBuiltIn =>
      $composableBuilder(column: $table.isBuiltIn, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$StatusRulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $StatusRulesTable,
          StatusRule,
          $$StatusRulesTableFilterComposer,
          $$StatusRulesTableOrderingComposer,
          $$StatusRulesTableAnnotationComposer,
          $$StatusRulesTableCreateCompanionBuilder,
          $$StatusRulesTableUpdateCompanionBuilder,
          (
            StatusRule,
            BaseReferences<_$AppDatabase, $StatusRulesTable, StatusRule>,
          ),
          StatusRule,
          PrefetchHooks Function()
        > {
  $$StatusRulesTableTableManager(_$AppDatabase db, $StatusRulesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StatusRulesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StatusRulesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StatusRulesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                Value<String> sourceDeviceId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<String> statusKey = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> thresholdDays = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatusRulesCompanion(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                statusKey: statusKey,
                name: name,
                thresholdDays: thresholdDays,
                isBuiltIn: isBuiltIn,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required DateTime updatedAt,
                Value<DateTime?> deletedAt = const Value.absent(),
                Value<int> syncVersion = const Value.absent(),
                required String sourceDeviceId,
                required String id,
                required String statusKey,
                required String name,
                Value<int> thresholdDays = const Value.absent(),
                Value<bool> isBuiltIn = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => StatusRulesCompanion.insert(
                updatedAt: updatedAt,
                deletedAt: deletedAt,
                syncVersion: syncVersion,
                sourceDeviceId: sourceDeviceId,
                id: id,
                statusKey: statusKey,
                name: name,
                thresholdDays: thresholdDays,
                isBuiltIn: isBuiltIn,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StatusRulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $StatusRulesTable,
      StatusRule,
      $$StatusRulesTableFilterComposer,
      $$StatusRulesTableOrderingComposer,
      $$StatusRulesTableAnnotationComposer,
      $$StatusRulesTableCreateCompanionBuilder,
      $$StatusRulesTableUpdateCompanionBuilder,
      (
        StatusRule,
        BaseReferences<_$AppDatabase, $StatusRulesTable, StatusRule>,
      ),
      StatusRule,
      PrefetchHooks Function()
    >;
typedef $$OffProductCacheTableCreateCompanionBuilder =
    OffProductCacheCompanion Function({
      required String barcode,
      required String name,
      Value<String?> brand,
      Value<String?> offCategoryTag,
      Value<String?> quantity,
      Value<String?> imageUrl,
      Value<String?> rawJson,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$OffProductCacheTableUpdateCompanionBuilder =
    OffProductCacheCompanion Function({
      Value<String> barcode,
      Value<String> name,
      Value<String?> brand,
      Value<String?> offCategoryTag,
      Value<String?> quantity,
      Value<String?> imageUrl,
      Value<String?> rawJson,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$OffProductCacheTableFilterComposer
    extends Composer<_$AppDatabase, $OffProductCacheTable> {
  $$OffProductCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get offCategoryTag => $composableBuilder(
    column: $table.offCategoryTag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OffProductCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $OffProductCacheTable> {
  $$OffProductCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get barcode => $composableBuilder(
    column: $table.barcode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get brand => $composableBuilder(
    column: $table.brand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get offCategoryTag => $composableBuilder(
    column: $table.offCategoryTag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get imageUrl => $composableBuilder(
    column: $table.imageUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OffProductCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $OffProductCacheTable> {
  $$OffProductCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get brand =>
      $composableBuilder(column: $table.brand, builder: (column) => column);

  GeneratedColumn<String> get offCategoryTag => $composableBuilder(
    column: $table.offCategoryTag,
    builder: (column) => column,
  );

  GeneratedColumn<String> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get imageUrl =>
      $composableBuilder(column: $table.imageUrl, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$OffProductCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $OffProductCacheTable,
          OffProductCacheData,
          $$OffProductCacheTableFilterComposer,
          $$OffProductCacheTableOrderingComposer,
          $$OffProductCacheTableAnnotationComposer,
          $$OffProductCacheTableCreateCompanionBuilder,
          $$OffProductCacheTableUpdateCompanionBuilder,
          (
            OffProductCacheData,
            BaseReferences<
              _$AppDatabase,
              $OffProductCacheTable,
              OffProductCacheData
            >,
          ),
          OffProductCacheData,
          PrefetchHooks Function()
        > {
  $$OffProductCacheTableTableManager(
    _$AppDatabase db,
    $OffProductCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OffProductCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OffProductCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$OffProductCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> barcode = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> brand = const Value.absent(),
                Value<String?> offCategoryTag = const Value.absent(),
                Value<String?> quantity = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> rawJson = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OffProductCacheCompanion(
                barcode: barcode,
                name: name,
                brand: brand,
                offCategoryTag: offCategoryTag,
                quantity: quantity,
                imageUrl: imageUrl,
                rawJson: rawJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String barcode,
                required String name,
                Value<String?> brand = const Value.absent(),
                Value<String?> offCategoryTag = const Value.absent(),
                Value<String?> quantity = const Value.absent(),
                Value<String?> imageUrl = const Value.absent(),
                Value<String?> rawJson = const Value.absent(),
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => OffProductCacheCompanion.insert(
                barcode: barcode,
                name: name,
                brand: brand,
                offCategoryTag: offCategoryTag,
                quantity: quantity,
                imageUrl: imageUrl,
                rawJson: rawJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OffProductCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $OffProductCacheTable,
      OffProductCacheData,
      $$OffProductCacheTableFilterComposer,
      $$OffProductCacheTableOrderingComposer,
      $$OffProductCacheTableAnnotationComposer,
      $$OffProductCacheTableCreateCompanionBuilder,
      $$OffProductCacheTableUpdateCompanionBuilder,
      (
        OffProductCacheData,
        BaseReferences<
          _$AppDatabase,
          $OffProductCacheTable,
          OffProductCacheData
        >,
      ),
      OffProductCacheData,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<int> expiringThresholdDays,
      Value<String?> backupFolderUri,
      Value<String?> backupFolderName,
      Value<int> retainedSnapshots,
      Value<bool> autoBackup,
      Value<DateTime?> lastBackupAt,
      Value<bool> contributeToOff,
      required String deviceId,
      Value<String?> backupDestination,
      Value<String?> driveBackupFolderId,
      Value<String?> googleAccountEmail,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<int> expiringThresholdDays,
      Value<String?> backupFolderUri,
      Value<String?> backupFolderName,
      Value<int> retainedSnapshots,
      Value<bool> autoBackup,
      Value<DateTime?> lastBackupAt,
      Value<bool> contributeToOff,
      Value<String> deviceId,
      Value<String?> backupDestination,
      Value<String?> driveBackupFolderId,
      Value<String?> googleAccountEmail,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get expiringThresholdDays => $composableBuilder(
    column: $table.expiringThresholdDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backupFolderUri => $composableBuilder(
    column: $table.backupFolderUri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backupFolderName => $composableBuilder(
    column: $table.backupFolderName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retainedSnapshots => $composableBuilder(
    column: $table.retainedSnapshots,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get autoBackup => $composableBuilder(
    column: $table.autoBackup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastBackupAt => $composableBuilder(
    column: $table.lastBackupAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get contributeToOff => $composableBuilder(
    column: $table.contributeToOff,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backupDestination => $composableBuilder(
    column: $table.backupDestination,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get driveBackupFolderId => $composableBuilder(
    column: $table.driveBackupFolderId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get googleAccountEmail => $composableBuilder(
    column: $table.googleAccountEmail,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get expiringThresholdDays => $composableBuilder(
    column: $table.expiringThresholdDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backupFolderUri => $composableBuilder(
    column: $table.backupFolderUri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backupFolderName => $composableBuilder(
    column: $table.backupFolderName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retainedSnapshots => $composableBuilder(
    column: $table.retainedSnapshots,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoBackup => $composableBuilder(
    column: $table.autoBackup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastBackupAt => $composableBuilder(
    column: $table.lastBackupAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get contributeToOff => $composableBuilder(
    column: $table.contributeToOff,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backupDestination => $composableBuilder(
    column: $table.backupDestination,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get driveBackupFolderId => $composableBuilder(
    column: $table.driveBackupFolderId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get googleAccountEmail => $composableBuilder(
    column: $table.googleAccountEmail,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get expiringThresholdDays => $composableBuilder(
    column: $table.expiringThresholdDays,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backupFolderUri => $composableBuilder(
    column: $table.backupFolderUri,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backupFolderName => $composableBuilder(
    column: $table.backupFolderName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retainedSnapshots => $composableBuilder(
    column: $table.retainedSnapshots,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get autoBackup => $composableBuilder(
    column: $table.autoBackup,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastBackupAt => $composableBuilder(
    column: $table.lastBackupAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get contributeToOff => $composableBuilder(
    column: $table.contributeToOff,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<String> get backupDestination => $composableBuilder(
    column: $table.backupDestination,
    builder: (column) => column,
  );

  GeneratedColumn<String> get driveBackupFolderId => $composableBuilder(
    column: $table.driveBackupFolderId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get googleAccountEmail => $composableBuilder(
    column: $table.googleAccountEmail,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTable,
          AppSetting,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSetting,
            BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
          ),
          AppSetting,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$AppDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> expiringThresholdDays = const Value.absent(),
                Value<String?> backupFolderUri = const Value.absent(),
                Value<String?> backupFolderName = const Value.absent(),
                Value<int> retainedSnapshots = const Value.absent(),
                Value<bool> autoBackup = const Value.absent(),
                Value<DateTime?> lastBackupAt = const Value.absent(),
                Value<bool> contributeToOff = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<String?> backupDestination = const Value.absent(),
                Value<String?> driveBackupFolderId = const Value.absent(),
                Value<String?> googleAccountEmail = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                expiringThresholdDays: expiringThresholdDays,
                backupFolderUri: backupFolderUri,
                backupFolderName: backupFolderName,
                retainedSnapshots: retainedSnapshots,
                autoBackup: autoBackup,
                lastBackupAt: lastBackupAt,
                contributeToOff: contributeToOff,
                deviceId: deviceId,
                backupDestination: backupDestination,
                driveBackupFolderId: driveBackupFolderId,
                googleAccountEmail: googleAccountEmail,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> expiringThresholdDays = const Value.absent(),
                Value<String?> backupFolderUri = const Value.absent(),
                Value<String?> backupFolderName = const Value.absent(),
                Value<int> retainedSnapshots = const Value.absent(),
                Value<bool> autoBackup = const Value.absent(),
                Value<DateTime?> lastBackupAt = const Value.absent(),
                Value<bool> contributeToOff = const Value.absent(),
                required String deviceId,
                Value<String?> backupDestination = const Value.absent(),
                Value<String?> driveBackupFolderId = const Value.absent(),
                Value<String?> googleAccountEmail = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                expiringThresholdDays: expiringThresholdDays,
                backupFolderUri: backupFolderUri,
                backupFolderName: backupFolderName,
                retainedSnapshots: retainedSnapshots,
                autoBackup: autoBackup,
                lastBackupAt: lastBackupAt,
                contributeToOff: contributeToOff,
                deviceId: deviceId,
                backupDestination: backupDestination,
                driveBackupFolderId: driveBackupFolderId,
                googleAccountEmail: googleAccountEmail,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTable,
      AppSetting,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSetting,
        BaseReferences<_$AppDatabase, $AppSettingsTable, AppSetting>,
      ),
      AppSetting,
      PrefetchHooks Function()
    >;
typedef $$SyncStateTableCreateCompanionBuilder = SyncStateCompanion Function({
  Value<int> id,
  Value<int> localChangeSeq,
  Value<int> lastSyncedSeq,
  Value<String?> lastSeenVersion,
  Value<String?> pantryFileId,
  Value<String?> pantryId,
  Value<DateTime?> lastSyncAt,
  Value<DateTime?> lastFullSyncAt,
});
typedef $$SyncStateTableUpdateCompanionBuilder = SyncStateCompanion Function({
  Value<int> id,
  Value<int> localChangeSeq,
  Value<int> lastSyncedSeq,
  Value<String?> lastSeenVersion,
  Value<String?> pantryFileId,
  Value<String?> pantryId,
  Value<DateTime?> lastSyncAt,
  Value<DateTime?> lastFullSyncAt,
});

class $$SyncStateTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get localChangeSeq => $composableBuilder(
    column: $table.localChangeSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSyncedSeq => $composableBuilder(
    column: $table.lastSyncedSeq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastSeenVersion => $composableBuilder(
    column: $table.lastSeenVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pantryFileId => $composableBuilder(
    column: $table.pantryFileId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStateTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get localChangeSeq => $composableBuilder(
    column: $table.localChangeSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSyncedSeq => $composableBuilder(
    column: $table.lastSyncedSeq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastSeenVersion => $composableBuilder(
    column: $table.lastSeenVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pantryFileId => $composableBuilder(
    column: $table.pantryFileId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pantryId => $composableBuilder(
    column: $table.pantryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStateTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get localChangeSeq => $composableBuilder(
    column: $table.localChangeSeq,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSyncedSeq => $composableBuilder(
    column: $table.lastSyncedSeq,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastSeenVersion => $composableBuilder(
    column: $table.lastSeenVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pantryFileId => $composableBuilder(
    column: $table.pantryFileId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pantryId =>
      $composableBuilder(column: $table.pantryId, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncAt => $composableBuilder(
    column: $table.lastSyncAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastFullSyncAt => $composableBuilder(
    column: $table.lastFullSyncAt,
    builder: (column) => column,
  );
}

class $$SyncStateTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStateTable,
          SyncStateRow,
          $$SyncStateTableFilterComposer,
          $$SyncStateTableOrderingComposer,
          $$SyncStateTableAnnotationComposer,
          $$SyncStateTableCreateCompanionBuilder,
          $$SyncStateTableUpdateCompanionBuilder,
          (
            SyncStateRow,
            BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>,
          ),
          SyncStateRow,
          PrefetchHooks Function()
        > {
  $$SyncStateTableTableManager(_$AppDatabase db, $SyncStateTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> localChangeSeq = const Value.absent(),
                Value<int> lastSyncedSeq = const Value.absent(),
                Value<String?> lastSeenVersion = const Value.absent(),
                Value<String?> pantryFileId = const Value.absent(),
                Value<String?> pantryId = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<DateTime?> lastFullSyncAt = const Value.absent(),
              }) => SyncStateCompanion(
                id: id,
                localChangeSeq: localChangeSeq,
                lastSyncedSeq: lastSyncedSeq,
                lastSeenVersion: lastSeenVersion,
                pantryFileId: pantryFileId,
                pantryId: pantryId,
                lastSyncAt: lastSyncAt,
                lastFullSyncAt: lastFullSyncAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> localChangeSeq = const Value.absent(),
                Value<int> lastSyncedSeq = const Value.absent(),
                Value<String?> lastSeenVersion = const Value.absent(),
                Value<String?> pantryFileId = const Value.absent(),
                Value<String?> pantryId = const Value.absent(),
                Value<DateTime?> lastSyncAt = const Value.absent(),
                Value<DateTime?> lastFullSyncAt = const Value.absent(),
              }) => SyncStateCompanion.insert(
                id: id,
                localChangeSeq: localChangeSeq,
                lastSyncedSeq: lastSyncedSeq,
                lastSeenVersion: lastSeenVersion,
                pantryFileId: pantryFileId,
                pantryId: pantryId,
                lastSyncAt: lastSyncAt,
                lastFullSyncAt: lastFullSyncAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStateTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStateTable,
      SyncStateRow,
      $$SyncStateTableFilterComposer,
      $$SyncStateTableOrderingComposer,
      $$SyncStateTableAnnotationComposer,
      $$SyncStateTableCreateCompanionBuilder,
      $$SyncStateTableUpdateCompanionBuilder,
      (
        SyncStateRow,
        BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateRow>,
      ),
      SyncStateRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$LocationsTableTableManager get locations =>
      $$LocationsTableTableManager(_db, _db.locations);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$ProductItemsTableTableManager get productItems =>
      $$ProductItemsTableTableManager(_db, _db.productItems);
  $$StatusRulesTableTableManager get statusRules =>
      $$StatusRulesTableTableManager(_db, _db.statusRules);
  $$OffProductCacheTableTableManager get offProductCache =>
      $$OffProductCacheTableTableManager(_db, _db.offProductCache);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
}

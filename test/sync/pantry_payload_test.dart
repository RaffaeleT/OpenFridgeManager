import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/sync/pantry_payload.dart';
import 'package:open_fridge_manager/data/sync/sync_applier.dart';
import 'package:open_fridge_manager/data/sync/sync_schema.dart';

import 'sync_rows.dart';

/// The shared file's format and its strict validation (ADR-11, D3 step 4).
void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.appSettingsDao.ensureSettings();
  });

  tearDown(() => db.close());

  /// A valid file: the seeded rows of a real database plus a product, a
  /// full tombstone and a stub.
  Future<Map<String, Object?>> validJson() async {
    final local = await SyncApplier(db).readLocalRows();
    final payload = PantryPayload(
      pantryId: 'pantry-1',
      writtenBy: 'dev-a',
      writtenAt: 1765584000,
      rows: {
        for (final spec in syncTables)
          spec.name: [
            ...local[spec.name]!.values,
            if (spec == productItemsSpec) ...[
              productRow('p-live'),
              productRow('p-dead', deletedAt: 1765500000),
              stubOf(productRow('p-stub', deletedAt: 1700000000)),
            ],
          ],
      },
    );
    return jsonDecode(PantryPayloadCodec.encode(payload))
        as Map<String, Object?>;
  }

  List<Object?> tableOf(Map<String, Object?> json, String table) =>
      (json['rows']! as Map<String, Object?>)[table]! as List<Object?>;

  Map<String, Object?> productOf(Map<String, Object?> json, String id) =>
      tableOf(
        json,
        productItemsSpec.name,
      ).cast<Map<String, Object?>>().firstWhere((row) => row['id'] == id);

  PantryPayloadProblem? problemOf(Object json, {String? expectedPantryId}) {
    final content = json is String ? json : jsonEncode(json);
    try {
      PantryPayloadCodec.decode(content, expectedPantryId: expectedPantryId);
      return null;
    } on PantryPayloadException catch (e) {
      return e.problem;
    }
  }

  test('a file round-trips with every value and metadata intact', () async {
    final json = await validJson();
    final content = jsonEncode(json);

    final decoded = PantryPayloadCodec.decode(
      content,
      expectedPantryId: 'pantry-1',
    );

    expect(decoded.pantryId, 'pantry-1');
    expect(decoded.writtenBy, 'dev-a');
    expect(decoded.writtenAt, 1765584000);
    expect(decoded.payloadVersion, kPantryPayloadVersion);
    expect(PantryPayloadCodec.encode(decoded), content);
    expect(isStub(decoded.rowsById(productItemsSpec.name)['p-stub']!), isTrue);
    for (final rule in decoded.rows[statusRulesSpec.name]!) {
      expect(rule.keys, isNot(contains('threshold_days')));
    }
  });

  test('an integral quantity is read as a double', () async {
    final json = await validJson();
    productOf(json, 'p-live')['quantity'] = 2;

    final decoded = PantryPayloadCodec.decode(jsonEncode(json));

    final quantity = decoded.rowsById(
      productItemsSpec.name,
    )['p-live']!['quantity'];
    expect(quantity, isA<double>());
    expect(quantity, 2.0);
  });

  test('the version is checked before the shape', () async {
    expect(
      problemOf({
        'format': kPantryFormat,
        'payloadVersion': kPantryPayloadVersion + 1,
        'something': 'else entirely',
      }),
      PantryPayloadProblem.tooNew,
    );
  });

  test('another pantry is refused', () async {
    expect(
      problemOf(await validJson(), expectedPantryId: 'pantry-2'),
      PantryPayloadProblem.wrongPantry,
    );
  });

  group('refuses', () {
    final cases =
        <String, (PantryPayloadProblem, void Function(Map<String, Object?>))>{
          'a wrong format': (
            PantryPayloadProblem.wrongFormat,
            (json) => json['format'] = 'something-else',
          ),
          'a version that is not a positive integer': (
            PantryPayloadProblem.malformed,
            (json) => json['payloadVersion'] = 0,
          ),
          'a missing header key': (
            PantryPayloadProblem.malformed,
            (json) => json.remove('writtenBy'),
          ),
          'an unknown header key': (
            PantryPayloadProblem.malformed,
            (json) => json['extra'] = true,
          ),
          'an empty pantry id': (
            PantryPayloadProblem.malformed,
            (json) => json['pantryId'] = '',
          ),
          'a writtenAt that is not an integer': (
            PantryPayloadProblem.malformed,
            (json) => json['writtenAt'] = '2026-12-13',
          ),
          'a missing table': (
            PantryPayloadProblem.malformed,
            (json) =>
                (json['rows']! as Map<String, Object?>).remove('locations'),
          ),
          'an unknown table': (
            PantryPayloadProblem.malformed,
            (json) => (json['rows']! as Map<String, Object?>)['shopping'] = [],
          ),
          'a table that is not a list': (
            PantryPayloadProblem.malformed,
            (json) => (json['rows']! as Map<String, Object?>)['locations'] = {},
          ),
          'a row that is not an object': (
            PantryPayloadProblem.malformed,
            (json) => tableOf(json, 'product_items').add('p'),
          ),
          'an unknown column': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['colour'] = 'red',
          ),
          'a missing column': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live').remove('notes'),
          ),
          'a device-local column': (
            PantryPayloadProblem.malformed,
            (json) =>
                (tableOf(json, 'status_rules').first!
                        as Map<String, Object?>)['threshold_days'] =
                    3,
          ),
          'a string that is not a string': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['name'] = 42,
          ),
          'null in a NOT NULL column': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['category_id'] = null,
          ),
          'a text shorter than its minimum': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['name'] = '',
          ),
          'a text longer than its maximum': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['name'] = 'x' * 201,
          ),
          'a boolean other than 0 and 1': (
            PantryPayloadProblem.malformed,
            (json) =>
                (tableOf(json, 'locations').first!
                        as Map<String, Object?>)['is_built_in'] =
                    2,
          ),
          'a JSON boolean': (
            PantryPayloadProblem.malformed,
            (json) =>
                (tableOf(json, 'locations').first!
                        as Map<String, Object?>)['is_built_in'] =
                    true,
          ),
          'a boolean spelled as a real': (
            PantryPayloadProblem.malformed,
            (json) =>
                (tableOf(json, 'locations').first!
                        as Map<String, Object?>)['is_built_in'] =
                    1.0,
          ),
          'an integer with a fraction': (
            PantryPayloadProblem.malformed,
            (json) =>
                (tableOf(json, 'locations').first!
                        as Map<String, Object?>)['sort_order'] =
                    1.5,
          ),
          'a timestamp that is not an integer': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['updated_at'] = '1765584000',
          ),
          'a real that is not a number': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-live')['quantity'] = '1',
          ),
          'a duplicate id': (
            PantryPayloadProblem.malformed,
            (json) => tableOf(
              json,
              'product_items',
            ).add({...productOf(json, 'p-live'), 'name': 'twin'}),
          ),
          'a stub that is not a tombstone': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-stub')['deleted_at'] = null,
          ),
          'a stub with one payload column': (
            PantryPayloadProblem.malformed,
            (json) => productOf(json, 'p-stub')['name'] = 'half',
          ),
          'a duplicate status_key': (
            PantryPayloadProblem.malformed,
            (json) => tableOf(json, 'status_rules').add({
              ...tableOf(json, 'status_rules').first! as Map<String, Object?>,
              'id': 'status_twin',
            }),
          ),
        };

    for (final entry in cases.entries) {
      test(entry.key, () async {
        final json = await validJson();
        expect(problemOf(json), isNull, reason: 'the base file is valid');
        final (problem, mutate) = entry.value;
        mutate(json);

        expect(problemOf(json), problem);
      });
    }

    test('content that is not JSON, or not an object', () {
      expect(problemOf('not json at all'), PantryPayloadProblem.notJson);
      expect(problemOf('[1, 2]'), PantryPayloadProblem.notJson);
    });
  });
}

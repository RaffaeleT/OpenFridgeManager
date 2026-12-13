import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/google/google_auth_service.dart';
import 'package:open_fridge_manager/data/google/google_scopes.dart';
import 'package:open_fridge_manager/data/sync/drive_pantry_membership.dart';
import 'package:open_fridge_manager/data/sync/drive_sync_transport.dart';
import 'package:open_fridge_manager/data/sync/sync_engine.dart';

import '../backup/fake_drive_server.dart';
import '../google/fake_google_auth_service.dart';
import 'sync_test_support.dart';

/// Two real sync engines meeting through `DriveSyncTransport` on the fake
/// Drive (ADR-11, C4).
void main() {
  late FakeDriveServer server;
  late SimClock clock;
  late List<SimDevice> devices;

  setUp(() {
    server = FakeDriveServer();
    clock = SimClock(DateTime(2026, 12, 1, 9));
    devices = [];
  });

  tearDown(() async {
    for (final device in devices) {
      await device.close();
    }
  });

  Future<SimDevice> device(String name) async {
    final created = await SimDevice.create(
      name,
      store: FakePantryStore(),
      clock: clock,
      transport: DriveSyncTransport(
        tokens: RotatingTokens(),
        httpClientFactory: server.client,
      ),
    );
    devices.add(created);
    return created;
  }

  int uploads() => server.log
      .where((l) => l.startsWith('PATCH /upload/drive/v3/files/'))
      .length;

  test('two devices converge, then stop writing', () async {
    final a = await device('dev-a');
    final b = await device('dev-b');
    await a.addProduct('milk', name: 'Latte è');
    await a.addProduct('eggs', name: 'Eggs');
    final created = await a.engine.createPantry();
    expect(created.isSuccess, isTrue, reason: '${created.failureOrNull}');

    // The second device of the same account finds the file by itself.
    final auth = FakeGoogleAuthService(
      account: const GoogleAccount(id: '1', email: 'a@example.com'),
    );
    await auth.connect();
    final found = await DrivePantryMembership(
      auth: auth,
      scopes: defaultGoogleScopes,
      httpClientFactory: server.client,
    ).findOwnPantries();
    final fileId = found.single.id;
    expect(fileId, (await a.engine.readMembership())!.fileId);

    final joined = await b.engine.join(fileId, mode: JoinMode.merge);
    expect(joined.isSuccess, isTrue, reason: '${joined.failureOrNull}');
    expect(await b.productNames(), ['Eggs', 'Latte è']);

    clock.advance(const Duration(minutes: 1));
    await a.renameProduct('milk', 'Milk A');
    await b.addProduct('rice', name: 'Rice');
    clock.advance(const Duration(minutes: 1));
    await b.deleteProduct('eggs');

    await syncUntilQuiet(devices);

    await expectConverged(devices);
    expect(await a.productNames(), ['Milk A', 'Rice']);
    expect(await b.productNames(), ['Milk A', 'Rice']);

    final written = uploads();
    final version = server.files[fileId]!.version;
    for (final trigger in SyncTrigger.values) {
      for (final each in devices) {
        expect((await each.sync(trigger)).uploaded, isFalse);
      }
    }
    expect(uploads(), written);
    expect(server.files[fileId]!.version, version);

    // The owner deletes the pantry: sync pauses, local data stay.
    server.files[fileId]!.trashed = true;
    final paused = await b.engine.sync();
    expect(paused.failureOrNull?.cause, SyncFailureReason.notFound);
    expect(await b.productNames(), ['Milk A', 'Rice']);
  });
}

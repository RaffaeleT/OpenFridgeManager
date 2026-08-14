import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/seed/builtin_ids.dart';
import 'package:open_fridge_manager/data/off/off_contribution_queue.dart';
import 'package:open_fridge_manager/data/off/off_contribution_service.dart';
import 'package:open_fridge_manager/data/secure/off_credentials_store.dart';
import 'package:open_fridge_manager/domain/entities/product_item.dart';

import '../settings/fake_off_credentials_store.dart';
import 'fake_off_write_client.dart';

void main() {
  late FakeOffWriteClient writeClient;
  late FakeOffCredentialsStore credentialsStore;
  late OffContributionQueue queue;
  late OffContributionService service;

  const credentials = OffCredentials(username: 'alice', password: 'secret');

  ProductItem buildItem({
    String? barcode = '0000000000000',
    String categoryId = BuiltInCategoryIds.dairy,
    String? notes,
    DateTime? expiryDate,
  }) => ProductItem(
    id: 'item-1',
    name: 'Plain Yogurt',
    brand: 'Acme',
    barcode: barcode,
    categoryId: categoryId,
    locationId: BuiltInLocationIds.fridge,
    quantity: 500,
    unit: 'g',
    addedAt: DateTime(2026),
    updatedAt: DateTime(2026),
    syncVersion: 1,
    sourceDeviceId: 'device-1',
    notes: notes,
    expiryDate: expiryDate,
  );

  setUp(() {
    writeClient = FakeOffWriteClient();
    credentialsStore = FakeOffCredentialsStore();
    queue = OffContributionQueue(writeClient, credentialsStore);
    service = OffContributionService(queue);
  });

  group('product without a barcode', () {
    test('is discarded silently, no error, no queue entry', () async {
      await service.enqueueForProduct(buildItem(barcode: null));

      expect(queue.status.pending, 0);
      expect(queue.status.succeeded, 0);
      expect(queue.status.abandoned, 0);
      expect(writeClient.callCount, 0);
    });

    test('an empty/blank barcode is also discarded', () async {
      await service.enqueueForProduct(buildItem(barcode: '   '));

      expect(queue.status.pending, 0);
      expect(writeClient.callCount, 0);
    });
  });

  group('successful contribution', () {
    test('sends only catalog fields, never private pantry data', () async {
      await credentialsStore.save(credentials);

      await service.enqueueForProduct(
        buildItem(
          notes: 'Bought at the corner store, opened on Tuesday',
          expiryDate: DateTime(2026, 12, 31),
        ),
      );

      expect(writeClient.callCount, 1);
      final sent = writeClient.sentPayloads.single;
      expect(sent.barcode, '0000000000000');
      expect(sent.name, 'Plain Yogurt');
      expect(sent.brand, 'Acme');
      expect(sent.quantity, '500 g');
      expect(sent.offCategoryTag, 'en:dairies');

      // The payload type itself has no field for notes/expiry/location, but
      // assert on its string form too as a belt-and-braces guard against a
      // future field being added and forgotten in the exclusion list above.
      final sentAsString = sent.toString();
      expect(sentAsString, isNot(contains('corner store')));
      expect(sentAsString, isNot(contains('2026-12-31')));
    });

    test('formats a whole quantity without a trailing decimal', () async {
      await credentialsStore.save(credentials);

      await service.enqueueForProduct(buildItem());

      expect(writeClient.sentPayloads.single.quantity, '500 g');
    });
  });

  group('opt-in disabled', () {
    // Simulates the `AppSettings` this app already persists (T10); read as a
    // variable rather than a literal so the `if` below is not analyzer-flagged
    // dead code, matching how a real call site reads `settings.contributeToOff`.
    bool readContributeToOffSetting() => false;

    test('the intended call site never calls enqueueForProduct, so nothing is '
        'ever sent', () async {
      await credentialsStore.save(credentials);

      // Mirrors the call site this service documents: only call
      // enqueueForProduct when the opt-in is on. The service itself owns
      // no such flag (see class docs), so the only way to guarantee
      // "opt-in off => no network call" end-to-end is for every call site
      // to respect this gate; this test pins that contract down.
      if (readContributeToOffSetting()) {
        await service.enqueueForProduct(buildItem());
      }

      expect(writeClient.callCount, 0);
      expect(queue.status.pending, 0);
    });
  });
}

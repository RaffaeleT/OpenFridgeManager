import 'package:flutter_test/flutter_test.dart';
import 'package:open_fridge_manager/data/db/app_database.dart';
import 'package:open_fridge_manager/data/off/off_failure_reason.dart';
import 'package:open_fridge_manager/data/off/off_lookup_service.dart';
import 'package:open_fridge_manager/data/off/off_product.dart';
import 'package:open_fridge_manager/data/repositories/off_product_cache_repository_impl.dart';
import 'package:open_fridge_manager/domain/repositories/off_product_cache_repository.dart';
import 'package:open_fridge_manager/core/result.dart';

import '../db/test_database.dart';
import 'fake_off_client.dart';

void main() {
  late AppDatabase db;
  late OffProductCacheRepository cache;
  late FakeOffClient client;
  late OffLookupService service;

  const barcode = '0000000000000';
  const ttl = Duration(days: 30);

  const product = OffProduct(
    barcode: barcode,
    name: 'Plain Yogurt',
    brand: 'Acme',
    categoriesTags: ['en:dairies', 'en:fermented-foods'],
    quantity: '500 g',
    imageUrl: 'https://example.com/img.jpg',
    rawJson: '{"code":"$barcode"}',
  );

  setUp(() {
    db = openTestDatabase();
    cache = OffProductCacheRepositoryImpl(db.offProductCacheDao);
    client = FakeOffClient();
    service = OffLookupService(client, cache, ttl: ttl);
  });
  tearDown(() => db.close());

  group('cache miss', () {
    test(
      'calls the network, maps the category and caches the result',
      () async {
        client.productToReturn = product;

        final result = await service.lookup(barcode, now: testNow);

        expect(result.isSuccess, isTrue);
        final lookup = result.valueOrNull!;
        expect(lookup.isStale, isFalse);
        expect(lookup.product.name, 'Plain Yogurt');
        expect(lookup.product.brand, 'Acme');
        expect(lookup.product.offCategoryTag, 'en:dairies');
        expect(client.callCount, 1);

        final cached = await cache.findByBarcode(barcode);
        expect(cached, isNotNull);
        expect(cached!.name, 'Plain Yogurt');
      },
    );

    test('maps unmatched categories to no offCategoryTag ("other")', () async {
      client.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Mystery item',
        categoriesTags: ['en:something-unknown'],
      );

      final result = await service.lookup(barcode, now: testNow);

      expect(result.valueOrNull?.product.offCategoryTag, isNull);
    });

    test('propagates a not-found failure without touching the cache', () async {
      client.failureToReturn = const Failure(
        'not found',
        cause: OffFailureReason.notFound,
      );

      final result = await service.lookup(barcode, now: testNow);

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.cause, OffFailureReason.notFound);
      expect(await cache.findByBarcode(barcode), isNull);
    });

    test('propagates a server-error failure without falling back', () async {
      client.failureToReturn = const Failure(
        'server error',
        cause: OffFailureReason.serverError,
      );

      final result = await service.lookup(barcode, now: testNow);

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.cause, OffFailureReason.serverError);
    });

    test('propagates a parsing failure without falling back', () async {
      client.failureToReturn = const Failure(
        'bad payload',
        cause: OffFailureReason.parsing,
      );

      final result = await service.lookup(barcode, now: testNow);

      expect(result.isFailure, isTrue);
      expect(result.failureOrNull?.cause, OffFailureReason.parsing);
    });

    test(
      'offline with nothing cached fails, there is nothing to fall back to',
      () async {
        client.failureToReturn = const Failure(
          'offline',
          cause: OffFailureReason.offline,
        );

        final result = await service.lookup(barcode, now: testNow);

        expect(result.isFailure, isTrue);
        expect(result.failureOrNull?.cause, OffFailureReason.offline);
      },
    );
  });

  group('cache hit', () {
    test('a fresh cache entry short-circuits the network entirely', () async {
      client.productToReturn = product;
      await service.lookup(barcode, now: testNow);
      expect(client.callCount, 1);

      final result = await service.lookup(barcode, now: testNow);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.isStale, isFalse);
      // No second network call: still 1.
      expect(client.callCount, 1);
    });

    test('an expired cache entry triggers a fresh network call', () async {
      client.productToReturn = product;
      await service.lookup(barcode, now: testNow);

      final wayLater = testNow.add(ttl + const Duration(days: 1));
      client.productToReturn = const OffProduct(
        barcode: barcode,
        name: 'Plain Yogurt (updated)',
        categoriesTags: ['en:dairies'],
      );

      final result = await service.lookup(barcode, now: wayLater);

      expect(result.valueOrNull?.product.name, 'Plain Yogurt (updated)');
      expect(result.valueOrNull?.isStale, isFalse);
      expect(client.callCount, 2);
    });
  });

  group('offline fallback (airplane mode)', () {
    test('an expired entry is returned as stale when the network is offline, '
        'instead of failing', () async {
      client.productToReturn = product;
      await service.lookup(barcode, now: testNow);

      final wayLater = testNow.add(ttl + const Duration(days: 1));
      client.failureToReturn = const Failure(
        'offline',
        cause: OffFailureReason.offline,
      );

      final result = await service.lookup(barcode, now: wayLater);

      expect(result.isSuccess, isTrue);
      final lookup = result.valueOrNull!;
      expect(lookup.isStale, isTrue);
      expect(lookup.product.name, 'Plain Yogurt');
    });

    test('an expired entry is also returned as stale on a timeout', () async {
      client.productToReturn = product;
      await service.lookup(barcode, now: testNow);

      final wayLater = testNow.add(ttl + const Duration(days: 1));
      client.failureToReturn = const Failure(
        'timed out',
        cause: OffFailureReason.timeout,
      );

      final result = await service.lookup(barcode, now: wayLater);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull?.isStale, isTrue);
    });
  });
}

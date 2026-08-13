import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../repositories/repository_providers.dart';
import 'off_client.dart';
import 'off_lookup_service.dart';

part 'off_providers.g.dart';

/// The client used to query Open Food Facts.
///
/// Not overridden in production; tests exercising [OffLookupService] inject a
/// fake [OffClient] directly into the service instead of going through this
/// provider, so no test ever performs a real network call.
@Riverpod(keepAlive: true)
OffClient offClient(Ref ref) => const RemoteOffClient();

/// Resolves a barcode to a product, combining the local cache with Open Food
/// Facts (see [OffLookupService] for the cache/TTL/offline strategy).
@Riverpod(keepAlive: true)
OffLookupService offLookupService(Ref ref) {
  final client = ref.watch(offClientProvider);
  final cache = ref.watch(offProductCacheRepositoryProvider);
  return OffLookupService(client, cache);
}

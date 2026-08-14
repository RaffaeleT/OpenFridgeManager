import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../secure/off_credentials_store.dart';
import 'off_contribution_queue.dart';
import 'off_contribution_service.dart';
import 'off_write_client.dart';

part 'off_contribution_providers.g.dart';

/// The client used to publish contributions to Open Food Facts.
///
/// Not overridden in production; tests exercising [OffContributionQueue]
/// inject a fake [OffWriteClient] directly instead of going through this
/// provider, so no test ever performs a real write against OFF.
@Riverpod(keepAlive: true)
OffWriteClient offWriteClient(Ref ref) => const RemoteOffWriteClient();

/// The single, app-wide contribution queue.
///
/// `keepAlive: true` because the queue holds in-memory state (pending
/// contributions, retry counters — see [OffContributionQueue] for why this
/// queue is not persisted) that must survive across widget rebuilds and
/// navigation for as long as the app process is alive.
@Riverpod(keepAlive: true)
OffContributionQueue offContributionQueue(Ref ref) {
  final writeClient = ref.watch(offWriteClientProvider);
  final credentialsStore = ref.watch(offCredentialsStoreProvider);
  return OffContributionQueue(writeClient, credentialsStore);
}

/// Resolves [ProductItem]s to Open Food Facts contributions and enqueues
/// them (see [OffContributionService] for the opt-in contract and exactly
/// which fields are sent).
@Riverpod(keepAlive: true)
OffContributionService offContributionService(Ref ref) {
  final queue = ref.watch(offContributionQueueProvider);
  return OffContributionService(queue);
}

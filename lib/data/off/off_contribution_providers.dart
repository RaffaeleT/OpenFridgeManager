import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../secure/off_credentials_resolver.dart';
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

/// The credentials used to *send* contributions: the user's own Open Food
/// Facts account when configured, otherwise the developer fallback account
/// compiled into this build (see [OffCredentialsResolver]).
///
/// # Why this is not the store the Settings UI uses
///
/// This provider must stay strictly separate from [offCredentialsStoreProvider]
/// and must never replace it in the Settings section. The settings form
/// pre-fills its fields from `store.read()` and writes them back verbatim on
/// "Save": handed the resolver, it would pre-fill the *fallback* password into
/// the password field and the next save would copy it into the user's
/// keystore, silently turning the shared developer account into the user's
/// "own" permanent credentials — which would then survive a build without the
/// fallback and keep being sent under the user's name. Settings therefore
/// reads and writes the raw user store; only the send path resolves a
/// fallback.
///
/// `keepAlive: true` to match the lifetime of the queue that depends on it,
/// so reading credentials never rebuilds the queue.
@Riverpod(keepAlive: true)
OffCredentialsResolver offCredentialsResolver(Ref ref) =>
    OffCredentialsResolver(ref.watch(offCredentialsStoreProvider));

/// The single, app-wide contribution queue.
///
/// `keepAlive: true` because the queue holds in-memory state (pending
/// contributions, retry counters — see [OffContributionQueue] for why this
/// queue is not persisted) that must survive across widget rebuilds and
/// navigation for as long as the app process is alive.
@Riverpod(keepAlive: true)
OffContributionQueue offContributionQueue(Ref ref) {
  final writeClient = ref.watch(offWriteClientProvider);
  final credentialsStore = ref.watch(offCredentialsResolverProvider);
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

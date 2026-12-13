import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/db/database_providers.dart';
import '../../data/sync/drive_pantry_membership.dart';
import '../../data/sync/sync_engine.dart';
import '../../data/sync/sync_providers.dart';

part 'sharing_providers.g.dart';

/// Riverpod retries a failed provider on its own by default. Not here: a
/// failed Drive read is shown with a button, and repeating silent token
/// requests behind the user's back is what ADR-11 asks to avoid.
Duration? _noRetry(int retryCount, Object error) => null;

/// This device's pantry membership, from the database only (no Google call).
@riverpod
Stream<SyncMembership?> syncMembership(Ref ref) {
  final database = ref.watch(databaseProvider);
  return database.syncStateDao.watch().map((state) {
    final fileId = state?.pantryFileId;
    final pantryId = state?.pantryId;
    return fileId == null || pantryId == null
        ? null
        : SyncMembership(
            fileId: fileId,
            pantryId: pantryId,
            lastSyncAt: state!.lastSyncAt,
          );
  });
}

/// The [SyncStatus] of the current engine.
@riverpod
class SharingSyncStatus extends _$SharingSyncStatus {
  @override
  SyncStatus build() {
    final engine = ref.watch(syncEngineProvider);
    if (engine == null) {
      return const SyncStatus();
    }
    final subscription = engine.statusChanges.listen((status) {
      state = status;
    });
    ref.onDispose(subscription.cancel);
    return engine.status;
  }
}

/// The pantry file as Drive describes it, to tell the owner from a member.
/// Watched only for a member.
@Riverpod(retry: _noRetry)
Future<DrivePantryFile> pantryFile(Ref ref, String fileId) async {
  final membership = ref.watch(drivePantryMembershipProvider)!;
  return membership.readFile(fileId);
}

/// Who has access to the pantry. Watched only for the owner.
@Riverpod(retry: _noRetry)
Future<List<DrivePantryMember>> pantryMembers(Ref ref, String fileId) async {
  final membership = ref.watch(drivePantryMembershipProvider)!;
  return membership.listMembers(fileId);
}

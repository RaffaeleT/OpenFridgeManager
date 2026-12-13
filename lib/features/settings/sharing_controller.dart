import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/result.dart';
import '../../data/sync/drive_pantry_membership.dart';
import '../../data/sync/sync_engine.dart';
import '../../data/sync/sync_providers.dart';
import '../../data/sync/sync_scheduler_provider.dart';
import '../../data/sync/sync_transport.dart';

part 'sharing_controller.g.dart';

/// The shared-pantry operations of Settings (ADR-11, D6), over
/// [DrivePantryMembership], [SyncEngine] and the scheduler.
///
/// Every failure is a `Result.failure` whose cause is a [SyncFailureReason].
/// Only [findOwnPantries] and [reconnect] open the Google UI; call them from
/// a user action.
class SharingController {
  /// Creates the controller bound to [_ref].
  SharingController(this._ref);

  final Ref _ref;

  /// INTERACTIVE. Authorizes the account and looks for the pantries it has
  /// already created. `null` when the user cancels.
  Future<Result<List<DrivePantryFile>?>> findOwnPantries() {
    return _drive((membership) async {
      if (await membership.authorize() == null) {
        return null;
      }
      return membership.findOwnPantries();
    });
  }

  /// Creates a pantry from this device's inventory.
  Future<Result<SyncReport>> createPantry() =>
      _membershipChange((engine) => engine.createPantry());

  /// What joining [fileId] would involve. Writes nothing.
  Future<Result<JoinPreview>> previewJoin(String fileId) {
    final engine = _engine();
    return engine == null
        ? Future.value(const Result.failure(_unavailable))
        : engine.previewJoin(fileId);
  }

  /// Joins the pantry [fileId] with the choice the user made.
  Future<Result<SyncReport>> join(String fileId, JoinMode mode) =>
      _membershipChange((engine) => engine.join(fileId, mode: mode));

  /// Leaves the pantry; the local data stay.
  Future<Result<SyncReport>> leave() =>
      _membershipChange((engine) => engine.leave());

  /// Trashes the file (owner only), then leaves. The membership is kept if
  /// the file could not be trashed.
  Future<Result<SyncReport>> deletePantry(String fileId) async {
    final trashed = await _drive(
      (membership) => membership.trashPantry(fileId),
    );
    final failure = trashed.failureOrNull;
    return failure == null ? leave() : Result.failure(failure);
  }

  /// Invites [email] to the pantry.
  Future<Result<void>> invite(String fileId, String email) =>
      _drive((membership) async {
        await membership.invite(fileId, email);
      });

  /// Revokes a member's access.
  Future<Result<void>> removeMember(String fileId, String permissionId) =>
      _drive((membership) => membership.removeMember(fileId, permissionId));

  /// INTERACTIVE. Authorizes Google again, then syncs. `false` when the user
  /// cancels.
  Future<Result<bool>> reconnect() async {
    final result = await _drive(
      (membership) async => await membership.authorize() != null,
    );
    if (result.valueOrNull ?? false) {
      await syncNow();
    }
    return result;
  }

  /// A complete cycle now. `null` when not in a pantry.
  Future<Result<SyncReport>?> syncNow() =>
      _ref.read(syncSchedulerProvider).syncNow();

  /// Creates, joins or leaves, then lets the scheduler start or stop.
  Future<Result<SyncReport>> _membershipChange(
    Future<Result<SyncReport>> Function(SyncEngine engine) operation,
  ) async {
    final engine = _engine();
    if (engine == null) {
      return const Result.failure(_unavailable);
    }
    // Read before the operation: the caller may be gone by the time it ends.
    final scheduler = _ref.read(syncSchedulerProvider);
    final result = await operation(engine);
    if (result.isSuccess) {
      // Not awaited: the operation is over, its check of the file need not
      // keep the user waiting.
      unawaited(scheduler.membershipChanged(result));
    }
    return result;
  }

  /// The engine, or `null` without Google — and during a restore, when
  /// reading it would open a database on the file being swapped.
  SyncEngine? _engine() => _ref.read(syncGateProvider).isSuspended
      ? null
      : _ref.read(syncEngineProvider);

  Future<Result<T>> _drive<T>(
    Future<T> Function(DrivePantryMembership membership) operation,
  ) async {
    final membership = _ref.read(drivePantryMembershipProvider);
    if (membership == null) {
      return const Result.failure(_unavailable);
    }
    try {
      return Result.success(await operation(membership));
    } on SyncTransportException catch (e) {
      return Result.failure(
        Failure(e.message, cause: syncFailureReasonOf(e.kind), details: e.http),
      );
    } on Object catch (e) {
      return Result.failure(Failure('$e', cause: SyncFailureReason.unexpected));
    }
  }

  static const Failure _unavailable = Failure(
    'Sharing is not available right now.',
    cause: SyncFailureReason.unexpected,
  );
}

/// The engine's reason matching a transport failure [kind].
SyncFailureReason syncFailureReasonOf(SyncTransportFailure kind) =>
    switch (kind) {
      SyncTransportFailure.notFound => SyncFailureReason.notFound,
      SyncTransportFailure.accessDenied => SyncFailureReason.accessDenied,
      SyncTransportFailure.authorizationRequired =>
        SyncFailureReason.authorizationRequired,
      SyncTransportFailure.network => SyncFailureReason.network,
      SyncTransportFailure.unexpected => SyncFailureReason.unexpected,
    };

/// The [SharingController] of the app.
@Riverpod(keepAlive: true)
SharingController sharingController(Ref ref) => SharingController(ref);

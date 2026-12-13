import 'package:http/http.dart' as http;

import '../backup/drive_backup_storage_client.dart';
import '../google/google_auth_service.dart';
import 'drive_pantry_rest.dart';
import 'drive_sync_transport.dart';
import 'sync_transport.dart';

/// What the app shows about a pantry file, before or after joining it.
class DrivePantryFile {
  /// Creates a description.
  const DrivePantryFile({
    required this.id,
    required this.name,
    required this.trashed,
    required this.ownedByMe,
    required this.canEdit,
    required this.canShare,
    this.ownerEmail,
    this.createdAt,
  });

  /// Drive file id: the invitation code (D6).
  final String id;

  /// File name.
  final String name;

  /// Whether the owner trashed it (the pantry was deleted).
  final bool trashed;

  /// Whether the connected account owns it.
  final bool ownedByMe;

  /// Whether this account may write it; without it a join is pointless.
  final bool canEdit;

  /// Whether this account may invite others.
  final bool canShare;

  /// Email of the owner, when Drive discloses it.
  final String? ownerEmail;

  /// When the file was created.
  final DateTime? createdAt;
}

/// Someone with access to the pantry file.
class DrivePantryMember {
  /// Creates a member.
  const DrivePantryMember({
    required this.permissionId,
    required this.role,
    required this.type,
    this.email,
    this.displayName,
    this.fromFolder = false,
  });

  /// Drive permission id, for [DrivePantryMembership.removeMember].
  final String permissionId;

  /// Drive role: `owner`, `writer`, `reader`, …
  final String role;

  /// Drive grantee type: `user`, `group`, `domain` or `anyone` (the last two
  /// only if someone changed the sharing from Drive itself).
  final String type;

  /// Email, for users and groups.
  final String? email;

  /// Name, when Drive discloses it.
  final String? displayName;

  /// Whether the access also comes from the Drive folder holding the file: it
  /// cannot be revoked from the file.
  final bool fromFolder;

  /// Whether this is the owner, who cannot be removed.
  bool get isOwner => role == 'owner';
}

/// The membership operations of the shared pantry on Drive (ADR-11, D6), for
/// the UI.
///
/// Every operation except [authorize] uses silent tokens only, and every
/// failure is a [SyncTransportException]. With `drive.file`, an account
/// cannot list what others shared with it: an invited member reaches the file
/// by its id (`extractDriveFileId`).
class DrivePantryMembership {
  /// Creates the operations for [scopes] (`pantryScopesFor`).
  DrivePantryMembership({
    required GoogleAuthService auth,
    required this.scopes,
    HttpClientFactory? httpClientFactory,
    Duration requestTimeout = DrivePantryRest.defaultRequestTimeout,
  }) : _auth = auth,
       _rest = DrivePantryRest(
         ScopedAccessTokenSource(auth, scopes),
         httpClientFactory: httpClientFactory,
         requestTimeout: requestTimeout,
       );

  final GoogleAuthService _auth;
  final DrivePantryRest _rest;

  /// The scopes of the pantry operations.
  final List<String> scopes;

  static const String _fileFields =
      'id,name,trashed,ownedByMe,createdTime,owners(emailAddress),'
      'capabilities(canEdit,canShare)';

  static const String _memberFields = 'id,type,role,emailAddress,displayName';

  /// INTERACTIVE. Signs in if needed and asks for the pantry [scopes]. Call
  /// only from a user action, before creating or joining a pantry and to
  /// reconnect. Returns `null` if the user cancels.
  Future<GoogleAccount?> authorize() async {
    try {
      return await _auth.connect(scopes: scopes);
    } on Object catch (e) {
      throw SyncTransportException(
        SyncTransportFailure.unexpected,
        'Google sign-in failed: $e',
      );
    }
  }

  /// The pantry files this account created, oldest first, found through the
  /// app's `appProperties` markers inside its own folder: the owner's second
  /// device needs no code. Empty when there is none; more than one only if
  /// several were created.
  Future<List<DrivePantryFile>> findOwnPantries() {
    return _rest.run('look for the pantry', (client) async {
      final folders = await DriveBackupFolderResolver(
        tokens: _rest.tokens,
        httpClientFactory: _rest.httpClientFactory,
      ).findAppFolders().timeout(_rest.requestTimeout);
      final found = <DrivePantryFile>[];
      for (final folderId in folders) {
        final entries = await _list(
          client,
          DrivePantryRest.files(),
          key: 'files',
          query: {
            'q':
                "'${DrivePantryRest.checkId(folderId)}' in parents and "
                'trashed = false and appProperties has '
                "{ key='${DriveBackupFolderResolver.roleKey}' and "
                "value='${DriveSyncTransport.pantryFileRole}' }",
            'fields': 'nextPageToken,files($_fileFields)',
            'orderBy': 'createdTime',
            'spaces': 'drive',
          },
        );
        found.addAll(entries.map(_file));
      }
      return found;
    });
  }

  /// Metadata of the file [fileId]. Fails with
  /// [SyncTransportFailure.notFound] when this account cannot see it.
  Future<DrivePantryFile> readFile(String fileId) {
    return _rest.run('read the pantry file', (client) async {
      final file = await _rest.sendForJson(
        client,
        http.Request(
          'GET',
          DrivePantryRest.files(
            [DrivePantryRest.checkId(fileId)],
            {'fields': _fileFields},
          ),
        ),
      );
      return _file(file);
    });
  }

  /// Gives [email] write access; Drive sends it the invitation mail.
  Future<DrivePantryMember> invite(String fileId, String email) {
    return _rest.run('invite to the pantry', (client) async {
      final permission = await _rest.sendForJson(
        client,
        DrivePantryRest.jsonRequest(
          'POST',
          DrivePantryRest.files(
            [DrivePantryRest.checkId(fileId), 'permissions'],
            {'sendNotificationEmail': 'true', 'fields': _memberFields},
          ),
          <String, String>{
            'role': 'writer',
            'type': 'user',
            'emailAddress': email.trim(),
          },
        ),
      );
      return _member(permission);
    });
  }

  /// Everyone with access to the file, the owner included. Those who also have
  /// access to its folder are marked [DrivePantryMember.fromFolder].
  Future<List<DrivePantryMember>> listMembers(String fileId) {
    return _rest.run('list the pantry members', (client) async {
      final entries = await _permissions(client, fileId);
      final fromFolder = await _folderGrants(client, fileId);
      return [for (final entry in entries) _member(entry, fromFolder)];
    });
  }

  /// Revokes a member's access (owner only). The member keeps its local copy
  /// (D6). A permission that is already gone counts as removed.
  Future<void> removeMember(String fileId, String permissionId) {
    return _rest.run('remove a pantry member', (client) async {
      final response = await _rest.send(
        client,
        http.Request(
          'DELETE',
          DrivePantryRest.files([
            DrivePantryRest.checkId(fileId),
            'permissions',
            DrivePantryRest.checkId(permissionId),
          ]),
        ),
      );
      if (!const {200, 204, 404}.contains(response.statusCode)) {
        throw DrivePantryRest.failureOf(response);
      }
    });
  }

  /// Deletes the pantry (D6, owner only): the file goes to the trash, where
  /// the owner can still recover it from Drive.
  Future<void> trashPantry(String fileId) {
    return _rest.run('delete the pantry', (client) async {
      await _rest.sendForJson(
        client,
        DrivePantryRest.jsonRequest(
          'PATCH',
          DrivePantryRest.files(
            [DrivePantryRest.checkId(fileId)],
            {'fields': 'id'},
          ),
          <String, bool>{'trashed': true},
        ),
      );
    });
  }

  /// The permissions of the file or folder [id].
  Future<List<Map<String, Object?>>> _permissions(
    http.Client client,
    String id,
  ) => _list(
    client,
    DrivePantryRest.files([DrivePantryRest.checkId(id), 'permissions']),
    key: 'permissions',
    query: {'fields': 'nextPageToken,permissions($_memberFields)'},
  );

  /// Permission ids, owner aside, of the folders holding [fileId]; a grantee
  /// has the same id on every file. Empty when they cannot be read: the member
  /// list is worth showing anyway.
  Future<Set<String>> _folderGrants(http.Client client, String fileId) async {
    try {
      final file = await _rest.sendForJson(
        client,
        http.Request(
          'GET',
          DrivePantryRest.files([fileId], {'fields': 'parents'}),
        ),
      );
      final parents = file['parents'];
      final grants = <String>{};
      if (parents is List) {
        for (final folderId in parents.whereType<String>()) {
          for (final entry in await _permissions(client, folderId)) {
            final grant = _member(entry);
            if (!grant.isOwner) {
              grants.add(grant.permissionId);
            }
          }
        }
      }
      return grants;
    } on Object {
      return const <String>{};
    }
  }

  /// Every entry of the list under [key], following `nextPageToken`.
  Future<List<Map<String, Object?>>> _list(
    http.Client client,
    Uri url, {
    required String key,
    required Map<String, String> query,
  }) async {
    final entries = <Map<String, Object?>>[];
    final seenTokens = <String>{};
    String? pageToken;
    do {
      final page = await _rest.sendForJson(
        client,
        http.Request(
          'GET',
          url.replace(
            queryParameters: {
              ...query,
              'pageSize': '100',
              'pageToken': ?pageToken,
            },
          ),
        ),
      );
      final found = page[key];
      if (found is List) {
        for (final entry in found) {
          if (entry is Map) {
            entries.add(entry.cast<String, Object?>());
          }
        }
      }
      final next = page['nextPageToken'];
      pageToken = next is String ? next : null;
      if (pageToken != null && !seenTokens.add(pageToken)) {
        throw const FormatException('Drive returned the same page twice.');
      }
    } while (pageToken != null);
    return entries;
  }

  static DrivePantryFile _file(Map<String, Object?> file) {
    final id = file['id'];
    final name = file['name'];
    if (id is! String || name is! String) {
      throw const FormatException('Drive returned an incomplete file.');
    }
    final capabilities = file['capabilities'];
    final owners = file['owners'];
    final owner = owners is List && owners.isNotEmpty ? owners.first : null;
    final ownerEmail = owner is Map ? owner['emailAddress'] : null;
    final createdTime = file['createdTime'];
    return DrivePantryFile(
      id: id,
      name: name,
      trashed: file['trashed'] == true,
      ownedByMe: file['ownedByMe'] == true,
      canEdit: capabilities is Map && capabilities['canEdit'] == true,
      canShare: capabilities is Map && capabilities['canShare'] == true,
      ownerEmail: ownerEmail is String ? ownerEmail : null,
      createdAt: createdTime is String ? DateTime.tryParse(createdTime) : null,
    );
  }

  static DrivePantryMember _member(
    Map<String, Object?> permission, [
    Set<String> folderGrants = const <String>{},
  ]) {
    final id = permission['id'];
    final role = permission['role'];
    final type = permission['type'];
    if (id is! String || role is! String || type is! String) {
      throw const FormatException('Drive returned an incomplete permission.');
    }
    final email = permission['emailAddress'];
    final displayName = permission['displayName'];
    return DrivePantryMember(
      permissionId: id,
      role: role,
      type: type,
      email: email is String ? email : null,
      displayName: displayName is String ? displayName : null,
      fromFolder: role != 'owner' && folderGrants.contains(id),
    );
  }
}

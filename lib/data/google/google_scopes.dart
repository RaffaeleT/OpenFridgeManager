/// OAuth scopes the app requests from Google.
///
/// Centralized on purpose: ADR-11 (D2) fixes `drive.file` for backups, but the
/// S0 spike may change what the shared pantry needs, and the scope must then be
/// replaced in one place. Nothing else in the app spells a scope URL.
const String googleDriveFileScope =
    'https://www.googleapis.com/auth/drive.file';

/// The **restricted** `drive` scope: option P2 of ADR-11 (D2). Requested only
/// for the shared pantry and only in builds made with
/// `--dart-define=SYNC_DRIVE_SCOPE=full`; backups never use it.
const String googleDriveScope = 'https://www.googleapis.com/auth/drive';

/// The scopes requested by [GoogleAuthService] unless a caller overrides them.
/// The backup uses these and nothing else.
const List<String> defaultGoogleScopes = <String>[googleDriveFileScope];

/// Value of `--dart-define=SYNC_DRIVE_SCOPE=…`; empty when not given.
const String syncDriveScopeOption = String.fromEnvironment('SYNC_DRIVE_SCOPE');

/// The scopes of the shared-pantry operations for the build option [option]:
/// `full` selects [googleDriveScope], anything else (the default) stays on
/// `drive.file`.
///
/// Whatever the scope, the code only reaches files by id, with
/// `'<id>' in parents`, or through the app's `appProperties` markers: it never
/// lists outside the app's own folders (ADR-11, D2).
List<String> pantryScopesFor(String option) =>
    option == 'full' ? const <String>[googleDriveScope] : defaultGoogleScopes;

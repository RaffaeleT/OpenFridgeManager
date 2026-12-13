/// OAuth scopes the app requests from Google.
///
/// Centralized on purpose: nothing else in the app spells a scope URL. Two
/// sets, never mixed (ADR-11, D2 and amendment E10):
///
/// - the backup: [defaultGoogleScopes], `drive.file` only;
/// - the shared pantry: [pantryScopesFor], the restricted `drive` by default.
const String googleDriveFileScope =
    'https://www.googleapis.com/auth/drive.file';

/// The **restricted** `drive` scope: option P2 of ADR-11 (D2), the default of
/// the shared-pantry operations since amendment E10. Backups never use it.
const String googleDriveScope = 'https://www.googleapis.com/auth/drive';

/// The scopes requested by [GoogleAuthService] unless a caller overrides them.
/// The backup uses these and nothing else, so an account that only backs up
/// is never asked for [googleDriveScope].
const List<String> defaultGoogleScopes = <String>[googleDriveFileScope];

/// Value of `--dart-define=SYNC_DRIVE_SCOPE=…`; empty when not given.
const String syncDriveScopeOption = String.fromEnvironment('SYNC_DRIVE_SCOPE');

/// The scopes of the shared-pantry operations for the build option [option]
/// (ADR-11, E10):
///
/// - absent (`''`) or `full`: [googleDriveScope], with which an invited
///   account opens the owner's file (verified on device);
/// - `file`: `drive.file` only, the way out of the restricted scope. Sharing
///   then works only between devices of the same account;
/// - anything else, a typo included: `drive.file` as well. An unknown value
///   must not end up asking for the broader scope.
///
/// Whatever the scope, the code only reaches files by id, with
/// `'<id>' in parents`, or through the app's `appProperties` markers: it never
/// lists outside the app's own folders (ADR-11, D2).
List<String> pantryScopesFor(String option) => switch (option) {
  '' || 'full' => const <String>[googleDriveScope],
  _ => defaultGoogleScopes,
};

/// OAuth scopes the app requests from Google.
///
/// Centralized on purpose: ADR-11 (D2) fixes `drive.file` for backups, but the
/// S0 spike may change what the shared pantry needs, and the scope must then be
/// replaced in one place. Nothing else in the app spells a scope URL.
const String googleDriveFileScope =
    'https://www.googleapis.com/auth/drive.file';

/// The scopes requested by [GoogleAuthService] unless a caller overrides them.
const List<String> defaultGoogleScopes = <String>[googleDriveFileScope];

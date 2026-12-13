import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'google_auth_service.dart';
import 'google_sign_in_auth_service.dart';

part 'google_auth_providers.g.dart';

/// The app's [GoogleAuthService].
///
/// Kept alive: the plugin is initialized once per process. Tests override it
/// with `FakeGoogleAuthService`. Consumers must check
/// [GoogleAuthService.isAvailable] before offering any Drive option.
@Riverpod(keepAlive: true)
GoogleAuthService googleAuthService(Ref ref) => GoogleSignInAuthService();

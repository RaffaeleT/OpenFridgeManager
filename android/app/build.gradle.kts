import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing configuration.
//
// `key.properties` holds the release keystore's location and passwords. It is
// never committed (see the repository's `.gitignore`) because it is, in
// effect, a secret alongside the keystore file it points at. Its absence is
// the *normal* state for a fresh checkout, a CI job that only builds debug,
// or a contributor who has not generated a release key yet — so its absence
// must not break `flutter build apk --debug` or `flutter test`, only make the
// release build fall back to the debug key with a build-time warning that is
// impossible to miss. See `docs/release.md` for how to generate the keystore
// and populate this file.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.openfridgemanager.open_fridge_manager"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.openfridgemanager.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // Falls back to the debug key when `key.properties` is absent so
            // `flutter build apk --debug`, `flutter test` and a first
            // `flutter build apk --release` on a fresh checkout keep working.
            // A release APK signed with the debug key is not fit to publish —
            // most visibly, Google Sign-In (used by the Drive backup feature)
            // is bound to a SHA-1 certificate fingerprint, and the debug key's
            // fingerprint is never the one registered for the app in the
            // Google Cloud OAuth client, so Drive sign-in fails silently in
            // that build. See `docs/release.md`, which this warning points to.
            if (hasReleaseKeystore) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                logger.warn(
                    "WARNING: android/key.properties not found; signing the " +
                        "release build with the DEBUG key. This build is NOT " +
                        "fit for distribution and Google Drive sign-in will " +
                        "fail on it. See docs/release.md to generate a " +
                        "release keystore."
                )
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

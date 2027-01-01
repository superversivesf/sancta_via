import com.android.build.gradle.internal.api.ApkVariantOutputImpl
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "net.superversive.sancta_via.devotionals"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications requires Java 8+ API desugaring on
        // Android (its scheduled-notification receivers use java.time);
        // without this AGP fails the :app consumer at build time. Mirrors
        // sancta_via_novena_companion/android/app/build.gradle.kts.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "net.superversive.sancta_via.devotionals"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val keystoreProperties = Properties()
    val keystorePropertiesFile = rootProject.file("app/key.properties")
    if (keystorePropertiesFile.exists()) {
        keystoreProperties.load(keystorePropertiesFile.inputStream())
    }

    // Release signing needs app/key.properties (gitignored, see key.properties.template).
    // Without it, fall back to debug keys so release builds still run locally.
    val hasReleaseKey = keystorePropertiesFile.exists()

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Signing with the release key requires android/app/key.properties
            // (gitignored, see key.properties.template). Signing with the DEBUG
            // key is an explicit opt-out for local release-run testing only -
            // never silent, and store uploads must never use it.
            signingConfig = run {
                val allowDebug = project.findProperty("allowDebugSigning") == "true" ||
                    System.getenv("SV_ALLOW_DEBUG_SIGNING") == "1"
                if (hasReleaseKey) {
                    signingConfigs.getByName("release")
                } else if (allowDebug) {
                    logger.warn("WARNING: release build signed with the DEBUG key (explicit opt-out) - never use for store uploads")
                    signingConfigs.getByName("debug")
                } else {
                    throw org.gradle.api.GradleException(
                        "Release build is unsigned: android/app/key.properties is missing. " +
                        "Generate keystores with tool/generate_keystores.sh (see fastlane/README.md). " +
                        "For a local release test only, set SV_ALLOW_DEBUG_SIGNING=1 or -PallowDebugSigning=true.")
                }
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// Per-ABI version codes, as F-Droid requires for Flutter apps: the build
// number is multiplied by 10 and the ABI digit (1 armeabi-v7a, 2 arm64-v8a,
// 3 x86_64) is added, so each split APK has its own, increasing version code.

val abiCodes = mapOf("armeabi-v7a" to 1, "arm64-v8a" to 2, "x86_64" to 3)
android.applicationVariants.configureEach {
    val variant = this
    variant.outputs.forEach { output ->
        val abiVersionCode = abiCodes[output.filters.find { it.filterType == "ABI" }?.identifier]
        if (abiVersionCode != null) {
            (output as ApkVariantOutputImpl).versionCodeOverride = variant.versionCode * 10 + abiVersionCode
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}

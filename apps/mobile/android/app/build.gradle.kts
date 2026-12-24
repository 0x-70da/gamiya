import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase configuration (google-services.json) is provided by the human via
// the GOOGLE_SERVICES_JSON_BASE64 secret in CI; apply its plugin only when
// the file exists so builds without Firebase config still succeed (push is
// then disabled at runtime).
if (file("google-services.json").exists() ||
    file("src/prod/google-services.json").exists()
) {
    apply(plugin = "com.google.gms.google-services")
    // The registered Firebase Android app is com.gamiya.app (prod flavor).
    // The dev flavor (com.gamiya.app.dev) has no Firebase app registered, so
    // skip its google-services processing; push stays disabled there until
    // a dev Firebase app is registered and its json lands in src/dev/.
    tasks.configureEach {
        if (name.contains("Dev") && name.contains("GoogleServices")) {
            enabled = false
        }
    }
}

val signingPropertiesFile = rootProject.file("key.properties")
val signingProperties = Properties()
if (signingPropertiesFile.exists()) {
    signingPropertiesFile.inputStream().use { input -> signingProperties.load(input) }
    val requiredSigningProperties = listOf(
        "storeFile",
        "storePassword",
        "keyAlias",
        "keyPassword",
    )
    val missingSigningProperties = requiredSigningProperties.filter {
        signingProperties.getProperty(it).isNullOrBlank()
    }
    check(missingSigningProperties.isEmpty()) {
        "key.properties is missing required entries: ${missingSigningProperties.joinToString()}."
    }
}

android {
    namespace = "com.gamiya.app"
    // flutter_local_notifications 23 requires compileSdk >= 37; targetSdk
    // stays at the Flutter default.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (AAR metadata check).
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Gamiya's Android application id is stable for local and future builds.
        applicationId = "com.gamiya.app"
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

    signingConfigs {
        create("release") {
            if (signingPropertiesFile.exists()) {
                storeFile = rootProject.file(signingProperties.getProperty("storeFile"))
                storePassword = signingProperties.getProperty("storePassword")
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
            }
        }
    }

    flavorDimensions += "env"
    productFlavors {
        create("prod") {
            dimension = "env"
            manifestPlaceholders["appLabel"] = "جمعيتي"
            manifestPlaceholders["deepLinkScheme"] = "com.gamiya.app"
        }
        create("dev") {
            dimension = "env"
            // Separate install identity so dev and prod builds coexist on
            // one phone (flutter run --flavor dev).
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appLabel"] = "جمعيتي Dev"
            manifestPlaceholders["deepLinkScheme"] = "com.gamiya.app.dev"
        }
    }

    buildTypes {
        release {
            // Local release-mode builds can still run without a keystore. CI
            // writes key.properties and signs actual releases with this config.
            signingConfig = if (signingPropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}

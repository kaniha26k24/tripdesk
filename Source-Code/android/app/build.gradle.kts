plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.kaniha.tripdesk"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Application ID — keep unchanged after release (see signing notes below).
        applicationId = "com.kaniha.tripdesk"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Load signing properties from local.properties (never committed to git).
    val localProperties = java.util.Properties()
    val localPropertiesFile = rootProject.file("local.properties")
    if (localPropertiesFile.exists()) {
        localPropertiesFile.inputStream().use { localProperties.load(it) }
    }
    val keyStore = localProperties.getProperty("keyStore", "")
    val keyStorePassword = localProperties.getProperty("keyStorePassword", "")
    val keyAlias = localProperties.getProperty("keyAlias", "")
    val keyPassword = localProperties.getProperty("keyPassword", "")

    val releaseSigningConfigured =
        keyStore.isNotEmpty() &&
        keyStorePassword.isNotEmpty() &&
        keyAlias.isNotEmpty() &&
        keyPassword.isNotEmpty() &&
        java.io.File(keyStore).exists()

    if (releaseSigningConfigured) {
        signingConfigs {
            create("release") {
                storeFile = java.io.File(keyStore)
                storePassword = keyStorePassword
                keyAlias = keyAlias
                keyPassword = keyPassword
            }
        }
    }

    buildTypes {
        release {
            if (releaseSigningConfigured) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                // No release keystore configured: fall back to debug keys so the
                // build still works, but the output is TEST-SIGNED, not
                // production-signed. Do not distribute this APK as a release.
                signingConfig = signingConfigs.getByName("debug")
            }
        }
        debug {
            signingConfig = signingConfigs.getByName("debug")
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

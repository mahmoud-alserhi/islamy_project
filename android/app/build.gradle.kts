import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Written by tool/create_upload_key.ps1 and never committed.
val keyFile = rootProject.file("key.properties")
val uploadKey = Properties().apply {
    if (keyFile.exists()) keyFile.inputStream().use { load(it) }
}

// Only a store build makes an app bundle.
val storeBuild = gradle.startParameter.taskNames.any { it.contains("bundle", ignoreCase = true) }

android {
    namespace = "com.mahmoudalserhi.islamy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    // Recordings that may not be redistributed live here, outside version
    // control. The app falls back to the bundled adhan when it is absent. A store
    // bundle leaves them out unless -PlicensedAudio says the rights are held.
    if (!storeBuild || project.hasProperty("licensedAudio")) {
        sourceSets.getByName("main").res.srcDir("src/privateAudio/res")
    }

    defaultConfig {
        applicationId = "com.mahmoudalserhi.islamy"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyFile.exists()) create("upload") {
            storeFile = file(uploadKey.getProperty("storeFile"))
            storePassword = uploadKey.getProperty("storePassword")
            keyAlias = uploadKey.getProperty("keyAlias")
            keyPassword = uploadKey.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            // Without an upload key the build still installs for testing, but
            // Google Play refuses it.
            if (!keyFile.exists() && storeBuild) {
                logger.warn("No android/key.properties: this bundle is signed with the debug key and cannot be uploaded.")
            }
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "upload" else "debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}

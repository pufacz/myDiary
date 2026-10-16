import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The app's own signing key, described in android/key.properties (not in git).
// Every build that will be installed on the phone must use the same key, or
// Android refuses the update and the only way forward deletes the diary.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}
val hasAppKey = !keystoreProperties.isEmpty

android {
    namespace = "com.example.memory_diary"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications needs java.time on older Android.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.memory_diary"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasAppKey) {
            create("app") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    // Release, debug and profile all use the same key, so `flutter run` in any
    // mode updates the installed app instead of replacing it.
    buildTypes.configureEach {
        if (hasAppKey) signingConfig = signingConfigs.getByName("app")
    }
}

// Without the key a debug build still works (signed with this machine's
// debug key), but a release build must not silently fall back to it.
gradle.taskGraph.whenReady {
    if (!hasAppKey && allTasks.any { it.name.endsWith("Release") }) {
        throw GradleException(
            "android/key.properties is missing, so this release build cannot " +
                "be signed with the app's own key. See \"Signing key\" in README.md."
        )
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

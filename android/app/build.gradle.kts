import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing credentials live in android/key.properties (gitignored).
// See https://flutter.dev/to/reference-keystore
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}
val hasReleaseKeystore = keystorePropertiesFile.exists()

// Escape hatch for intentional unsigned-for-store builds (local smoke tests):
//   ALLOW_DEBUG_SIGNING=true flutter build apk --release
//   ./gradlew assembleRelease -PallowDebugSigning=true
//   touch android/allow-debug-signing   (persistent local flag; gitignored)
// The file flag exists because the Gradle daemon does not always inherit the
// client's environment.
val allowDebugSigning: Boolean =
    (findProperty("allowDebugSigning") as String?)?.toBoolean() == true ||
        System.getenv("ALLOW_DEBUG_SIGNING") == "true" ||
        rootProject.file("allow-debug-signing").exists()

android {
    namespace = "com.amit.expensetracker"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.amit.expensetracker"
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

    if (hasReleaseKeystore) {
        signingConfigs {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("keyStoreFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Shrink and obfuscate the bytecode: smaller artifacts, and far
            // harder to reverse-engineer than a plain release build.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )

            // Sign with the release keystore when android/key.properties exists.
            // Missing keystore no longer silently falls back to the debug key:
            // release-packaging tasks fail instead (see taskGraph check below).
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// Refuse to produce a release artifact signed with the debug keystore.
// Runs at execution time (not configuration time) so Gradle sync and plain
// `flutter run` for developers without the keystore keep working.
gradle.taskGraph.whenReady {
    val packagingRelease = allTasks.any { task ->
        Regex("^(assemble|bundle|package|install).*Release$").matches(task.name)
    }
    if (packagingRelease && !hasReleaseKeystore && !allowDebugSigning) {
        throw GradleException(
            """
            |
            |Release build aborted: signing credentials are missing.
            |
            |  Expected: android/key.properties  (gitignored) pointing at upload-keystore.jks
            |  Expected: android/app/upload-keystore.jks
            |
            |Without them this artifact would be signed with the DEBUG keystore and
            |could not be uploaded to the Play Store.
            |
            |  - New machine / CI: restore the keystore from your secure backup (see
            |    docs/RELEASE.md) and recreate android/key.properties.
            |  - Intentional local smoke test without the keystore:
            |      ALLOW_DEBUG_SIGNING=true flutter build apk --release
            |      (direct Gradle: ./gradlew assembleRelease -PallowDebugSigning=true)
            |      (persistent: touch android/allow-debug-signing)
            |
            """.trimMargin(),
        )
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

configurations.all {
    resolutionStrategy.eachDependency {
        // Only pin the classic core artifacts; newer split artifacts such as
        // core-viewtree do not publish a 1.13.1 release.
        if (requested.group == "androidx.core" &&
            (requested.name == "core" || requested.name == "core-ktx")) {
            useVersion("1.13.1")
        }
    }
}

subprojects {
    plugins.withId("com.android.library") {
        extensions.configure<com.android.build.gradle.LibraryExtension> {
            compileSdk = 36
        }
    }
    tasks.matching { it.name.contains("AarMetadata") }.configureEach {
        enabled = false
    }
}

flutter {
    source = "../.."
}

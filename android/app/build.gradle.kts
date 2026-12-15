import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val isPreview = providers.gradleProperty("certyPreview").orNull == "true"

android {
    namespace = "app.certy.certy"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.certy.wallet"
        manifestPlaceholders["certyLabel"] = if (isPreview) "Certy 테스트" else "Certy"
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

    val keys = rootProject.file("key.properties")
    if (isPreview) {
        // A disposable runner key must never sign the production application ID.
        buildTypes.getByName("release") {
            applicationIdSuffix = ".preview"
            signingConfig = signingConfigs.getByName("debug")
        }
    } else if (keys.exists()) {
        val values = Properties().apply { keys.inputStream().use { load(it) } }
        signingConfigs.create("production") {
            keyAlias = values.getProperty("keyAlias")
            keyPassword = values.getProperty("keyPassword")
            storeFile = file(values.getProperty("storeFile"))
            storePassword = values.getProperty("storePassword")
        }
        buildTypes.getByName("release").signingConfig = signingConfigs.getByName("production")
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.mlkit:text-recognition-korean:16.0.1")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

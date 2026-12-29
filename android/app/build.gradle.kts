import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing comes from android/key.properties, which is never
// committed (see RELEASE.md). Without it, release builds fall back to the
// debug key so CI can still check that the app builds.
val keyProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val hasReleaseKey = keyProperties.getProperty("storeFile") != null

// The AdMob app id is not a secret, but the real one stays out of git:
// pass -PADMOB_APP_ID=ca-app-pub-xxx~yyy or set admobAppId in
// key.properties. Debug builds always use Google's published test app id.
val testAdmobAppId = "ca-app-pub-3940256099942544~3347511713"
val admobAppId: String = (project.findProperty("ADMOB_APP_ID") as String?)
    ?: keyProperties.getProperty("admobAppId")
    ?: testAdmobAppId

// The Play Games project id (a number from Play Console > Play Games
// Services) turns on cloud save. Not a secret; pass -PPLAY_GAMES_APP_ID=...
// or set playGamesAppId in key.properties. Without it, cloud save is off.
val playGamesAppId: String = (project.findProperty("PLAY_GAMES_APP_ID") as String?)
    ?: keyProperties.getProperty("playGamesAppId")
    ?: ""

android {
    namespace = "com.dreamloom.idle"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.dreamloom.idle"
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = testAdmobAppId
        resValue("string", "game_services_project_id", playGamesAppId)
    }

    // Test builds: one fixed, PUBLIC test key (android/test-signing/, or the
    // same key from the TEST_KEYSTORE_B64 secret), set by test-apk.yml, so
    // each test build installs over the last and keeps progress. It is
    // public, so it must never sign a Play build: see the check below.
    val testKeystore = System.getenv("DREAMLOOM_TEST_KEYSTORE")?.let { file(it) }
    signingConfigs {
        if (testKeystore != null && testKeystore.exists()) {
            create("test") {
                storeFile = testKeystore
                storePassword = "dreamloom-test"
                keyAlias = "dreamloom-test"
                keyPassword = "dreamloom-test"
            }
        }
        if (hasReleaseKey) {
            require(!keyProperties.getProperty("storeFile").orEmpty().contains("test-signing")) {
                "The public test key must never sign a release build."
            }
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            manifestPlaceholders["admobAppId"] = admobAppId
            signingConfig = if (System.getenv("DREAMLOOM_UNSIGNED") == "true") {
                // The Play bundle that the owner signs on their own computer
                // (tool/play_signing/).
                null
            } else if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else if (signingConfigs.findByName("test") != null) {
                signingConfigs.getByName("test")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("com.android.installreferrer:installreferrer:2.2")
    implementation("com.google.android.gms:play-services-games-v2:20.1.2")
    // The store's own review window (review_service.dart).
    implementation("com.google.android.play:review:2.0.2")
}

flutter {
    source = "../.."
}

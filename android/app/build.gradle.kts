import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties().apply {
    val localPropertiesFile = rootProject.file("local.properties")
    if (localPropertiesFile.exists()) {
        localPropertiesFile.inputStream().use { load(it) }
    }
}

val keyProperties = Properties().apply {
    val keyPropertiesFile = rootProject.file("key.properties")
    if (keyPropertiesFile.exists()) {
        keyPropertiesFile.inputStream().use { load(it) }
    }
}

val mapsApiKey: String = localProperties.getProperty("MAPS_API_KEY", "").trim()
val placesApiKey: String = localProperties
    .getProperty("PLACES_API_KEY", mapsApiKey)
    .trim()

fun escapeBuildConfigString(value: String): String =
    "\"" + value.replace("\\", "\\\\").replace("\"", "\\\"") + "\""

android {
    namespace = "com.capstone.smart_shopping_assistant"
    // permission_handler_android requires Android API 37.  This affects the
    // compile-time SDK only; targetSdk and minSdk retain Flutter's defaults.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.capstone.smart_shopping_assistant"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        manifestPlaceholders["MAPS_API_KEY"] =
            mapsApiKey.ifEmpty { "UNCONFIGURED" }
        manifestPlaceholders["PLACES_API_KEY"] =
            placesApiKey.ifEmpty { "UNCONFIGURED" }
        buildConfigField(
            "String",
            "MAPS_API_KEY",
            escapeBuildConfigString(mapsApiKey),
        )
        buildConfigField(
            "String",
            "PLACES_API_KEY",
            escapeBuildConfigString(placesApiKey),
        )
    }

    signingConfigs {
        val storeFilePath = keyProperties.getProperty("storeFile", "").trim()
        val releaseStoreFile = if (storeFilePath.isNotEmpty()) {
            rootProject.file(storeFilePath)
        } else {
            null
        }
        if (releaseStoreFile != null && releaseStoreFile.exists()) {
            create("release") {
                storeFile = releaseStoreFile
                storePassword = keyProperties.getProperty("storePassword", "")
                keyAlias = keyProperties.getProperty("keyAlias", "")
                keyPassword = keyProperties.getProperty("keyPassword", "")
            }
        }
    }

    buildTypes {
        release {
            val customRelease = signingConfigs.findByName("release")
            signingConfig = customRelease ?: signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.android.gms:play-services-location:21.2.0")
}

import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// === ЗАГРУЗКА key.properties ===
val keystoreProperties = Properties().apply {
    val keystoreFile = rootProject.file("key.properties")
    if (keystoreFile.exists()) {
        load(FileInputStream(keystoreFile))
    } else {
        println("Warning: key.properties not found. Release signing may fail.")
    }
}

val localProperties = Properties().apply {
    val localFile = rootProject.file("local.properties")
    if (localFile.exists()) {
        load(FileInputStream(localFile))
    }
}

val flutterVersionCode = localProperties.getProperty("flutter.versionCode")?.toInt() ?: 1
val flutterVersionName = localProperties.getProperty("flutter.versionName") ?: "1.0"

android {
    namespace = "com.example.smart_tracker"
    compileSdk = 36

    defaultConfig {
        applicationId = "com.example.smart_tracker"
        minSdk = flutter.minSdkVersion
        targetSdk = 34
        versionCode = flutterVersionCode
        versionName = flutterVersionName

        manifestPlaceholders.putAll(
            mapOf(
                "usesCleartextTraffic" to "true"
            )
        )
    }

    // === ИСПРАВЛЕННЫЙ signingConfigs с null-safe ===
    signingConfigs {
        create("release") {
            val alias = keystoreProperties["keyAlias"] as? String
            val keyPass = keystoreProperties["keyPassword"] as? String
            val storePass = keystoreProperties["storePassword"] as? String
            val storePath = keystoreProperties["storeFile"] as? String

            if (alias == null || keyPass == null || storePass == null || storePath == null) {
                println("Warning: Missing signing keys in key.properties. Using debug signing for release.")
                // Use debug signing config as fallback
            } else {
                // Check if keystore file exists
                val keystoreFile = file(storePath)
                if (keystoreFile.exists()) {
                    keyAlias = alias
                    keyPassword = keyPass
                    storeFile = keystoreFile
                    storePassword = storePass
                } else {
                    println("Warning: Keystore file not found at $storePath. Using debug signing for release.")
                }
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // Only set signing config if keystore is properly configured
            val alias = keystoreProperties["keyAlias"] as? String
            val keyPass = keystoreProperties["keyPassword"] as? String
            val storePass = keystoreProperties["storePassword"] as? String
            val storePath = keystoreProperties["storeFile"] as? String
            
            if (alias != null && keyPass != null && storePass != null && storePath != null) {
                val keystoreFile = file(storePath)
                if (keystoreFile.exists()) {
                    signingConfig = signingConfigs.getByName("release")
                } else {
                    signingConfig = signingConfigs.getByName("debug")
                }
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }
}

flutter {
    source = "../.."
}

dependencies {}
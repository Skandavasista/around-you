import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")

    // Firebase configuration
    id("com.google.gms.google-services")

    id("kotlin-android")

    // Flutter Gradle plugin must be applied after Android and Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Load release signing credentials if available.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")

if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(
        FileInputStream(keystorePropertiesFile)
    )
}

android {
    namespace = "com.arounds.you"

    compileSdk = flutter.compileSdkVersion

    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.arounds.you"

        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?

            storeFile =
                (keystoreProperties["storeFile"] as String?)
                    ?.let { file(it) }

            storePassword =
                keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
    release {
        // Google Play Store release requires upload signing.
        signingConfig = signingConfigs.getByName("release")
    }
}
}

flutter {
    source = "../.."
}
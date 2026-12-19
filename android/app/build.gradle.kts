plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.isil_konfor"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.example.isil_konfor"
        minSdk = 26 // Health Connect minimum API 26 gerektirir
        targetSdk = 37
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
            // R8 küçültme KAPALI: shared_preferences gibi eklentilerin Dart'tan
            // JNI ile çağrılan metotlarını silip uygulamayı açılışta kilitliyordu
            // (NoSuchMethodError ... SharedPreferencesApiRegistrar.getAll).
            // APK yalnızca birkaç MB büyür, açılış güvenilir olur.
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    applicationVariants.all {
        val variant = this
        outputs.all {
            (this as com.android.build.gradle.internal.api.BaseVariantOutputImpl).outputFileName =
                "IsilKonfor-v${variant.versionName}.apk"
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

tasks.matching { it.name == "assembleRelease" }.configureEach {
    doLast {
        val appVersion = android.defaultConfig.versionName ?: "1.0.0"
        val flutterApkDir = file("${rootProject.projectDir}/../build/app/outputs/flutter-apk")
        val src = File(flutterApkDir, "app-release.apk")
        val dest = File(flutterApkDir, "IsilKonfor-v$appVersion.apk")
        if (src.exists()) {
            src.copyTo(dest, overwrite = true)
        }
    }
}

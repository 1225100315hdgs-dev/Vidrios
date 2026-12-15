import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Llave de firma de publicación. Se lee de android/key.properties, que NO se
// sube al repositorio (ver .gitignore y android/key.properties.example).
val propiedadesLlave = Properties().apply {
    val archivo = rootProject.file("key.properties")
    if (archivo.exists()) load(FileInputStream(archivo))
}
val hayLlave = rootProject.file("key.properties").exists()

android {
    namespace = "com.tunegocio.vidrio_presupuestos"
    compileSdk = 37 // flutter_local_notifications y androidx.core 1.19 lo piden
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications usa APIs de fecha de Java 8+ que se
        // "desazucaran" para Android anteriores.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Debe coincidir con el paquete registrado en Firebase
        // (android/app/google-services.json). No lo cambies después de publicar:
        // la tienda lo tomaría como otra app.
        applicationId = "com.tunegocio.vidrio_presupuestos"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // firebase_messaging 17 y flutter_local_notifications 23 piden API 24.
        minSdk = maxOf(flutter.minSdkVersion, 24)
        multiDexEnabled = true
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = propiedadesLlave["keyAlias"] as String?
            keyPassword = propiedadesLlave["keyPassword"] as String?
            storeFile = (propiedadesLlave["storeFile"] as String?)?.let { file(it) }
            storePassword = propiedadesLlave["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            // Con key.properties firma con tu llave; sin él usa la de depuración
            // para que `flutter run --release` siga funcionando en pruebas.
            signingConfig = if (hayLlave) signingConfigs.getByName("release")
                            else signingConfigs.getByName("debug")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

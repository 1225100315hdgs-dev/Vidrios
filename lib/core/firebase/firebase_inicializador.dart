import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;

import '../../firebase_options.dart';
import '../config/entorno.dart';

/// Inicializa Firebase una sola vez, con persistencia sin conexión.
class FirebaseInicializador {
  FirebaseInicializador._();

  static Future<void> inicializar() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }

    // App Check: Firebase lo exige para usar Gemini (Vidrín). En la versión
    // publicada usa Play Integrity; con `flutter run` usa el proveedor de
    // depuración. Si falla (por ejemplo, un teléfono sin servicios de Google)
    // la app sigue funcionando; solo Vidrín no podrá responder.
    if (!kIsWeb && !Entorno.usarEmulador) {
      try {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: kDebugMode
              ? AndroidDebugProvider(
                  debugToken: Entorno.tokenDepuracionAppCheck.isEmpty
                      ? null
                      : Entorno.tokenDepuracionAppCheck)
              : const AndroidPlayIntegrityProvider(),
        );
      } catch (_) {
        // Sin App Check: la IA mostrará un mensaje claro al intentar usarla.
      }
    }

    // Caché local de Firestore: permite consultar y capturar sin internet;
    // los cambios se sincronizan solos al volver la conexión.
    // Debe fijarse antes de la primera lectura o escritura.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );

    if (Entorno.usarEmulador) {
      final host = Entorno.hostEmulador.isNotEmpty
          ? Entorno.hostEmulador
          : (Platform.isAndroid ? '10.0.2.2' : 'localhost');
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    }
  }

  /// Traduce errores de arranque a un mensaje para el usuario.
  static String mensajeError(Object error) {
    if (error is UnsupportedError &&
        (error.message ?? '').contains('flutterfire configure')) {
      return 'Falta la configuración de Firebase.\n'
          'Ejecuta "flutterfire configure" (docs/ETAPA_1.md, paso 4).';
    }
    if (error is FirebaseException) {
      return 'No se pudo conectar con Firebase (${error.code}).\n'
          'Revisa google-services.json y tu conexión.';
    }
    return 'No se pudo iniciar la aplicación.\n$error';
  }
}

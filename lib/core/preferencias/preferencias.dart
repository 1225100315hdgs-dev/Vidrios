import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/entorno.dart';
import '../firebase/firebase_inicializador.dart';
import '../notificaciones/notificaciones.dart';

/// Resultado del arranque: lo que la app necesita antes de mostrarse.
class Arranque {
  const Arranque({required this.preferencias});
  final SharedPreferences preferencias;
}

Future<Arranque> arranqueReal() async {
  final espera = Future<void>.delayed(Entorno.duracionMinimaSplash);
  await FirebaseInicializador.inicializar();
  // Si las notificaciones fallan, la app arranca igual (solo sin avisos).
  try {
    await Notificaciones.instancia.inicializar();
  } catch (_) {}
  final prefs = await SharedPreferences.getInstance();
  await initializeDateFormatting('es_MX');
  await espera;
  return Arranque(preferencias: prefs);
}

/// Inicialización de Firebase y preferencias, mientras se ve el Splash.
/// Sin reintento automático: si falla, el Splash muestra el error y un botón
/// "Reintentar" (ref.invalidate).
final arranqueProvider = FutureProvider<Arranque>(
  (ref) => arranqueReal(),
  retry: (intento, error) => null,
);

/// SharedPreferences ya cargadas (null mientras el arranque no termina).
final preferenciasProvider = Provider<SharedPreferences?>(
  (ref) => ref.watch(arranqueProvider).value?.preferencias,
);

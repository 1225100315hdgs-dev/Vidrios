import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/demo/modo_demo.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/widgets/comunes.dart';
import '../../auth/data/auth_repositorio.dart';

/// Cierra la sesión en este teléfono y quita sus recordatorios. Funciona
/// también sin internet: nada que dependa de la red la detiene.
Future<void> cerrarSesion(BuildContext context, WidgetRef ref, {bool preguntar = true}) async {
  // Se toman antes: al terminar, esta pantalla ya no existe.
  final demo = ref.read(modoDemoProvider);
  final modoDemo = ref.read(modoDemoProvider.notifier);
  final prefs = ref.read(preferenciasProvider);
  final repo = ref.read(authRepositorioProvider);
  if (preguntar) {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Cerrar sesión',
      mensaje: '¿Quieres salir de la app?',
      aceptar: 'Salir',
    );
    if (!ok) return;
  }
  if (demo) {
    modoDemo.salir();
    return;
  }
  await Notificaciones.instancia.salir(prefs);
  await repo.cerrarSesion();
}

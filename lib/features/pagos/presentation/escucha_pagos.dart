import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../data/pagos_repositorio.dart';
import '../domain/pago.dart';

/// Avisa al momento cuando cambia un pago. Al administrador, cuando un cliente
/// avisa que pagó; al cliente, cuando la vidriería confirma (o no encuentra)
/// su pago. Lo ya visto se guarda en el teléfono, así que también avisa de lo
/// que cambió mientras la app estaba cerrada.
///
/// Envuelve la pantalla principal de cada quien: las pestañas del
/// administrador y el inicio del cliente.
class EscuchaPagos extends ConsumerWidget {
  const EscuchaPagos({super.key, required this.child});

  final Widget child;

  void _revisar(BuildContext context, WidgetRef ref, List<AvisoPago> pagos) {
    final sesion = ref.read(sesionActualProvider);
    final prefs = ref.read(preferenciasProvider);
    if (prefs == null || sesion.negocioId == null) return;
    final clave = 'pagos_vistos_${sesion.negocioId}_${sesion.uid}';
    final guardado = prefs.getString(clave);
    Map<String, String> vistos = {};
    if (guardado != null) {
      try {
        vistos = Map<String, String>.from(jsonDecode(guardado) as Map);
      } catch (_) {}
    }
    final (cambios, nuevo) = CambiosPago.detectar(vistos, pagos);
    if (cambios.isEmpty && guardado != null) return;
    unawaited(prefs.setString(clave, jsonEncode(nuevo)));
    // La primera vez solo se toma nota: no se avisa de pagos viejos.
    if (guardado == null) return;
    // El cliente no puede leer la lista completa: su propio nombre sobra.
    final cotizaciones = sesion.esAdmin
        ? ref.read(presupuestosProvider).value ?? const <Presupuesto>[]
        : const <Presupuesto>[];
    for (final c in cambios) {
      final a = c.aviso;
      final nombre = cotizaciones.where((p) => p.id == a.presupuestoId).firstOrNull?.clienteNombre ?? 'Un cliente';
      final aviso = CambiosPago.mensaje(a, esAdmin: sesion.esAdmin, clienteNombre: nombre);
      if (aviso == null) continue;
      final (titulo, cuerpo) = aviso;
      Notificaciones.instancia
          .avisoPago(titulo: titulo, cuerpo: cuerpo, presupuestoId: a.presupuestoId)
          .catchError((Object _) {});
      if (!context.mounted) continue;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text('$titulo: $cuerpo'),
          duration: const Duration(seconds: 6),
          // Con botón, Flutter deja el aviso fijo; aquí se quita solo.
          persist: false,
          action: SnackBarAction(
            label: 'Ver',
            onPressed: () {
              if (!context.mounted) return;
              context.push(
                sesion.esAdmin ? Rutas.presupuesto(a.presupuestoId) : Rutas.clienteCotizacion(a.presupuestoId),
              );
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El administrador ve todos los pagos; el cliente, los suyos.
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    ref.listen(esAdmin ? pagosTodosProvider : misPagosProvider, (_, s) {
      final lista = s.value;
      if (lista != null) _revisar(context, ref, lista);
    });
    return child;
  }
}

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/cobro.dart';

/// Datos de cobro en la nube (negocios/{n}/configuracion/cobro): los ven los
/// clientes con cuenta para pagar desde la app.
final datosCobroNubeProvider = StreamProvider<DatosCobro?>((ref) {
  final s = ref.watch(sesionActualProvider);
  final n = s.negocioId;
  if (n == null || !s.activa) return Stream.value(null);
  return ref.watch(rutasFsProvider).datosCobro(n).snapshots().map((d) {
    final m = d.data();
    return m == null ? null : DatosCobro.desdeMapa(Map<String, Object?>.from(m));
  });
});

/// Datos de cobro del negocio. Antes se guardaban solo en el teléfono; si ya
/// están en la nube se usan esos, si no, los del teléfono (y al guardar se
/// suben para que los clientes los vean).
class DatosCobroNotifier extends Notifier<DatosCobro> {
  String get _clave => 'datos_cobro_${ref.read(sesionActualProvider).negocioId ?? ''}';

  @override
  DatosCobro build() {
    ref.watch(sesionActualProvider);
    final nube = ref.watch(datosCobroNubeProvider).value;
    if (nube != null) return nube;
    final texto = ref.watch(preferenciasProvider)?.getString(_clave);
    if (texto == null) return const DatosCobro();
    try {
      return DatosCobro.desdeMapa(Map<String, Object?>.from(jsonDecode(texto) as Map));
    } catch (_) {
      return const DatosCobro();
    }
  }

  Future<void> guardar(DatosCobro d) async {
    state = d;
    await ref.read(preferenciasProvider)?.setString(_clave, jsonEncode(d.aMapa()));
    final s = ref.read(sesionActualProvider);
    if (s.esAdmin && s.negocioId != null) {
      await ref.read(rutasFsProvider).datosCobro(s.negocioId!).set(d.aMapa()).sinEsperarServidor();
    }
  }
}

final datosCobroProvider = NotifierProvider<DatosCobroNotifier, DatosCobro>(DatosCobroNotifier.new);

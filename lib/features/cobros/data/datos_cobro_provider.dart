import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferencias/preferencias.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/cobro.dart';

/// Datos de cobro guardados solo en este teléfono (por negocio): la liga de
/// pago y la cuenta para transferencias no se suben a la nube.
class DatosCobroNotifier extends Notifier<DatosCobro> {
  String get _clave => 'datos_cobro_${ref.read(sesionActualProvider).negocioId ?? ''}';

  @override
  DatosCobro build() {
    ref.watch(sesionActualProvider);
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
  }
}

final datosCobroProvider =
    NotifierProvider<DatosCobroNotifier, DatosCobro>(DatosCobroNotifier.new);

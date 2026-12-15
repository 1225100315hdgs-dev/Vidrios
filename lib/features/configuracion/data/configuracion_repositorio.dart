import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/configuracion_negocio.dart';
import '../../../core/firebase/sin_conexion.dart';

class ConfiguracionRepositorio {
  ConfiguracionRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  Stream<ConfiguracionNegocio> observar() {
    final n = _sesion.negocioId;
    if (n == null || !_sesion.activa) {
      return Stream.value(const ConfiguracionNegocio());
    }
    return _rutas
        .configuracion(n)
        .snapshots()
        .map((d) => ConfiguracionNegocio.desdeMapa(d.data()));
  }

  Future<void> guardar(ConfiguracionNegocio anterior, ConfiguracionNegocio c) async {
    final n = _sesion.negocioId!;
    try {
      final lote = _rutas.db.batch()
        ..set(_rutas.configuracion(n), {
          ...c.aMapa(),
          'actualizadoEn': FieldValue.serverTimestamp(),
        })
        // El nombre también vive en negocios/{n}.
        ..update(_rutas.negocio(n), {'nombre': c.nombre.trim()});
      Bitacora.enLote(lote, _rutas, _sesion,
          accion: 'configuracion',
          coleccion: 'configuracion',
          documentoId: 'negocio',
          antes: 'IVA ${anterior.ivaPct}% (${anterior.aplicaIva}) · '
              '${anterior.parametros.resumenReglas()}',
          despues: 'IVA ${c.ivaPct}% (${c.aplicaIva}) · '
              '${c.parametros.resumenReglas()}');
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final configuracionRepositorioProvider = Provider<ConfiguracionRepositorio>(
    (ref) => ConfiguracionRepositorio(
        ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

/// Configuración vigente del negocio (valores predeterminados mientras carga).
final configuracionProvider = StreamProvider<ConfiguracionNegocio>(
    (ref) => ref.watch(configuracionRepositorioProvider).observar());

final configuracionActualProvider = Provider<ConfiguracionNegocio>((ref) =>
    ref.watch(configuracionProvider).value ?? const ConfiguracionNegocio());

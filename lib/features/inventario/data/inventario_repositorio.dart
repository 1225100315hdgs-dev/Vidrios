import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/inventario.dart';

/// Existencias del taller (negocios/{n}/inventario).
class InventarioRepositorio {
  InventarioRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  Stream<List<ArticuloInventario>> articulos() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas
        .inventario(_n)
        .snapshots()
        .map((s) => ArticuloInventario.ordenar(s.docs.map((d) => ArticuloInventario.desdeMapa(d.id, d.data()))));
  }

  Future<void> _commit(WriteBatch lote) async {
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  /// Alta o edición (solo administrador).
  Future<void> guardar(ArticuloInventario a) {
    final ref = a.id.isEmpty ? _rutas.inventario(_n).doc() : _rutas.inventario(_n).doc(a.id);
    final lote = _rutas.db.batch()..set(ref, {...a.aMapa(), 'actualizadoEn': FieldValue.serverTimestamp()});
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: a.id.isEmpty ? 'crear' : 'editar',
      coleccion: 'inventario',
      documentoId: ref.id,
      despues: '${a.nombre}: ${a.existencia}',
    );
    return _commit(lote);
  }

  /// Suma o resta existencias (cualquier usuario). Usa incremento atómico
  /// para que dos teléfonos no se pisen.
  Future<void> ajustar(ArticuloInventario a, double delta, {String motivo = ''}) {
    if (delta == 0) return Future.value();
    final lote = _rutas.db.batch()
      ..update(_rutas.inventario(_n).doc(a.id), {
        'cantidad': FieldValue.increment(delta),
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'existencias',
      coleccion: 'inventario',
      documentoId: a.id,
      antes: a.existencia,
      despues:
          '${delta > 0 ? '+' : ''}${ArticuloInventario.numero(delta)} ${a.unidad}'
          '${motivo.isEmpty ? '' : ' ($motivo)'}',
    );
    return _commit(lote);
  }

  Future<void> eliminar(ArticuloInventario a) {
    final lote = _rutas.db.batch()..delete(_rutas.inventario(_n).doc(a.id));
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'eliminar',
      coleccion: 'inventario',
      documentoId: a.id,
      antes: a.nombre,
    );
    return _commit(lote);
  }
}

final inventarioRepositorioProvider = Provider<InventarioRepositorio>(
  (ref) => InventarioRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final inventarioProvider = StreamProvider<List<ArticuloInventario>>(
  (ref) => ref.watch(inventarioRepositorioProvider).articulos(),
);

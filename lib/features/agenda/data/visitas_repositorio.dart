import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/visita.dart';

/// Agenda de visitas técnicas (negocios/{n}/visitas).
class VisitasRepositorio {
  VisitasRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  /// Visitas desde hace 60 días en adelante, por fecha.
  Stream<List<Visita>> visitas() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    final desde = DateTime.now().subtract(const Duration(days: 60));
    return _rutas
        .visitas(_n)
        .where('fecha', isGreaterThanOrEqualTo: Timestamp.fromDate(desde))
        .orderBy('fecha')
        .limit(500)
        .snapshots()
        .map((s) => s.docs.map((d) => Visita.desdeMapa(d.id, d.data())).toList());
  }

  /// Crea (id vacío) o actualiza la visita. Devuelve el id.
  Future<String> guardar(Visita v) async {
    final nueva = v.id.isEmpty;
    final ref = nueva ? _rutas.visitas(_n).doc() : _rutas.visitas(_n).doc(v.id);
    final datos = Visita(
      id: ref.id,
      clienteId: v.clienteId,
      clienteNombre: v.clienteNombre,
      telefono: v.telefono,
      direccion: v.direccion,
      fecha: v.fecha,
      duracionMin: v.duracionMin,
      notas: v.notas,
      estado: v.estado,
      creadoPor: nueva ? (_sesion.uid ?? '') : v.creadoPor,
      creadoPorNombre: nueva ? (_sesion.nombre ?? '') : v.creadoPorNombre,
    ).aMapa(Timestamp.fromDate(v.fecha));
    final lote = _rutas.db.batch()..set(ref, datos);
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: nueva ? 'crear' : 'editar',
      coleccion: 'visitas',
      documentoId: ref.id,
      despues: '${v.clienteNombre} ${v.fecha.toIso8601String()}',
    );
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
    return ref.id;
  }

  Future<void> cambiarEstado(Visita v, EstadoVisita estado) => guardar(v.copiar(estado: estado));

  Future<void> eliminar(Visita v) async {
    final lote = _rutas.db.batch()..delete(_rutas.visitas(_n).doc(v.id));
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'eliminar',
      coleccion: 'visitas',
      documentoId: v.id,
      antes: v.clienteNombre,
    );
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final visitasRepositorioProvider = Provider<VisitasRepositorio>(
  (ref) => VisitasRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final visitasProvider = StreamProvider<List<Visita>>((ref) => ref.watch(visitasRepositorioProvider).visitas());

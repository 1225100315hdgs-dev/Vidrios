import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/seguimiento.dart';

/// Seguimiento de trabajos aprobados (negocios/{n}/seguimiento/{presupuestoId}).
class SeguimientoRepositorio {
  SeguimientoRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  Stream<Seguimiento?> observar(String presupuestoId) {
    if (_sesion.negocioId == null) return Stream.value(null);
    return _rutas.seguimiento(_n).doc(presupuestoId).snapshots().map((d) {
      final m = d.data();
      return m == null ? null : Seguimiento.desdeMapa(d.id, m);
    });
  }

  Stream<List<Seguimiento>> todos() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas
        .seguimiento(_n)
        .snapshots()
        .map((s) => s.docs.map((d) => Seguimiento.desdeMapa(d.id, d.data())).toList());
  }

  /// Pasa el trabajo a [etapa]. Solo en cotizaciones aprobadas.
  Future<void> cambiarEtapa(Presupuesto p, EtapaTrabajo etapa, Seguimiento? actual) async {
    if (!LineaTrabajo.puedeAvanzar(p)) {
      throw const Fallo('El seguimiento empieza cuando el cliente aprueba la cotización.');
    }
    if (etapa == EtapaTrabajo.cotizado) {
      throw const Fallo('"Cotizado" no se puede elegir en un trabajo aprobado.');
    }
    final ref = _rutas.seguimiento(_n).doc(p.id);
    final lote = _rutas.db.batch()
      ..set(ref, {
        'presupuestoId': p.id,
        'folio': p.folio,
        'clienteNombre': p.clienteNombre,
        'etapa': etapa.valor,
        'historial': LineaTrabajo.historialCon(
          actual,
          etapa,
          cuando: DateTime.now(),
          porNombre: _sesion.nombre ?? '',
          aFecha: Timestamp.fromDate,
        ),
        'actualizadoEn': FieldValue.serverTimestamp(),
        'actualizadoPor': _sesion.uid,
      });
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'seguimiento',
      coleccion: 'seguimiento',
      documentoId: p.id,
      antes: actual?.etapa.valor ?? 'aprobado',
      despues: etapa.valor,
    );
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final seguimientoRepositorioProvider = Provider<SeguimientoRepositorio>(
  (ref) => SeguimientoRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final seguimientoProvider = StreamProvider.autoDispose.family<Seguimiento?, String>(
  (ref, id) => ref.watch(seguimientoRepositorioProvider).observar(id),
);

final seguimientosProvider = StreamProvider<List<Seguimiento>>(
  (ref) => ref.watch(seguimientoRepositorioProvider).todos(),
);

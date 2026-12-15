import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../../clientes/domain/cliente.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/puntos.dart';

/// Movimientos del programa de puntos (negocios/{n}/puntos). No se editan:
/// para corregir se agrega un ajuste.
class PuntosRepositorio {
  PuntosRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  Stream<List<MovimientoPuntos>> todos() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.puntos(_n).limit(2000).snapshots().map((s) =>
        s.docs.map((d) => MovimientoPuntos.desdeMapa(d.id, d.data())).toList()
          ..sort((a, b) => b.fecha.compareTo(a.fecha)));
  }

  Future<void> _crear(DocumentReference<Map<String, dynamic>> ref, Map<String, Object?> datos,
      String descripcionBitacora) async {
    final lote = _rutas.db.batch()
      ..set(ref, {
        ...datos,
        'fecha': FieldValue.serverTimestamp(),
        'creadoPor': _sesion.uid,
        'creadoPorNombre': _sesion.nombre ?? '',
      });
    Bitacora.enLote(lote, _rutas, _sesion,
        accion: 'puntos', coleccion: 'puntos', documentoId: ref.id, despues: descripcionBitacora);
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(e.code == 'permission-denied'
          ? 'No se pudo registrar: esa compra ya se acreditó o no tienes permiso.'
          : Fallo.mensajeFirestore(e.code));
    }
  }

  /// Acredita los puntos de una cotización aprobada (una sola vez).
  Future<void> acreditarCompra(Presupuesto p) {
    final puntos = ProgramaPuntos.puntosPorCompra(p.totalCentavos);
    if (puntos <= 0) throw const Fallo('El importe no alcanza para puntos.');
    return _crear(
      _rutas.puntos(_n).doc(ProgramaPuntos.idCompra(p.id)),
      {
        'clienteId': p.clienteId,
        'clienteNombre': p.clienteNombre,
        'tipo': TipoMovimiento.compra.valor,
        'puntos': puntos,
        'descripcion': 'Compra ${p.folio}',
        'presupuestoId': p.id,
      },
      '+$puntos ${p.clienteNombre} (${p.folio})',
    );
  }

  Future<void> recomendacion(Cliente c, String aQuien) => _crear(
        _rutas.puntos(_n).doc(),
        {
          'clienteId': c.id,
          'clienteNombre': c.nombre,
          'tipo': TipoMovimiento.recomendacion.valor,
          'puntos': ProgramaPuntos.puntosRecomendacion,
          'descripcion': aQuien.trim().isEmpty
              ? 'Recomendación'
              : 'Recomendó a ${aQuien.trim()}',
          'presupuestoId': '',
        },
        '+${ProgramaPuntos.puntosRecomendacion} ${c.nombre} (recomendación)',
      );

  /// Canje (solo administrador): resta [puntos] del saldo.
  Future<void> canjear(Cliente c, int puntos, int saldo, String nota) {
    final error = ProgramaPuntos.validarCanje(puntos, saldo);
    if (error != null) throw Fallo(error);
    return _crear(
      _rutas.puntos(_n).doc(),
      {
        'clienteId': c.id,
        'clienteNombre': c.nombre,
        'tipo': TipoMovimiento.canje.valor,
        'puntos': -puntos,
        'descripcion': nota.trim().isEmpty ? 'Canje por descuento' : nota.trim(),
        'presupuestoId': '',
      },
      '-$puntos ${c.nombre} (canje)',
    );
  }

  /// Ajuste manual (solo administrador), positivo o negativo.
  Future<void> ajustar(Cliente c, int puntos, String motivo) {
    if (puntos == 0) throw const Fallo('Escribe cuántos puntos sumar o restar.');
    return _crear(
      _rutas.puntos(_n).doc(),
      {
        'clienteId': c.id,
        'clienteNombre': c.nombre,
        'tipo': TipoMovimiento.ajuste.valor,
        'puntos': puntos,
        'descripcion': motivo.trim().isEmpty ? 'Ajuste' : motivo.trim(),
        'presupuestoId': '',
      },
      '$puntos ${c.nombre} (ajuste)',
    );
  }
}

final puntosRepositorioProvider = Provider<PuntosRepositorio>((ref) =>
    PuntosRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

final movimientosPuntosProvider = StreamProvider<List<MovimientoPuntos>>(
    (ref) => ref.watch(puntosRepositorioProvider).todos());

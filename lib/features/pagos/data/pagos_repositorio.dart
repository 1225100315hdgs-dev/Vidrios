import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../../cliente_app/data/cliente_app_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/pago.dart';

/// Avisos de pago: el cliente dice "Ya pagué" y el administrador confirma.
/// Gratis: no hay pasarela ni funciones en la nube (plan Spark).
class PagosRepositorio {
  PagosRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n {
    final n = _sesion.negocioId;
    if (n == null) throw const Fallo('Sesión no disponible.');
    return n;
  }

  Stream<AvisoPago?> observar(String presupuestoId) {
    if (_sesion.negocioId == null) return Stream.value(null);
    return _rutas.pagos(_n).doc(presupuestoId).snapshots().map((d) {
      final m = d.data();
      return m == null ? null : AvisoPago.desdeMapa(d.id, m);
    });
  }

  /// Solo administrador: pagos que los clientes avisaron y falta revisar.
  Stream<List<AvisoPago>> porRevisar() {
    if (!_sesion.esAdmin) return Stream.value(const []);
    return _rutas
        .pagos(_n)
        .where('estado', isEqualTo: EstadoPago.avisado.valor)
        .snapshots()
        .map(
          (s) =>
              [for (final d in s.docs) AvisoPago.desdeMapa(d.id, d.data())]
                ..sort((a, b) => (b.avisadoEn ?? DateTime(2000)).compareTo(a.avisadoEn ?? DateTime(2000))),
        );
  }

  /// Solo administrador: todos los pagos del negocio (para el resumen).
  Stream<List<AvisoPago>> todos() {
    if (!_sesion.esAdmin || _sesion.negocioId == null) return Stream.value(const []);
    return _rutas.pagos(_n).snapshots().map((s) => [for (final d in s.docs) AvisoPago.desdeMapa(d.id, d.data())]);
  }

  /// Los pagos de varias cotizaciones (el cliente solo puede leerlos uno por
  /// uno). Emite la lista cada vez que cambia cualquiera.
  Stream<List<AvisoPago>> varios(List<String> ids) {
    if (ids.isEmpty) return Stream.value(const []);
    late final StreamController<List<AvisoPago>> control;
    final ultimos = <String, AvisoPago?>{};
    final subs = <StreamSubscription<AvisoPago?>>[];
    void emitir() {
      if (ultimos.length == ids.length) control.add([for (final v in ultimos.values) ?v]);
    }

    control = StreamController<List<AvisoPago>>(
      onListen: () {
        for (final id in ids) {
          subs.add(
            observar(id).listen(
              (a) {
                ultimos[id] = a;
                emitir();
              },
              onError: (Object _) {
                // Sin permiso o sin red para uno: se cuenta como sin pago.
                ultimos[id] = null;
                emitir();
              },
            ),
          );
        }
      },
      onCancel: () async {
        for (final s in subs) {
          await s.cancel();
        }
      },
    );
    return control.stream;
  }

  static String? validar(Presupuesto p, int montoCentavos) {
    if (p.estado != EstadoPresupuesto.aceptado) {
      return 'Primero acepta la cotización.';
    }
    if (montoCentavos <= 0) return 'Elige cuánto pagas.';
    if (montoCentavos > p.totalCentavos) return 'El pago no puede ser mayor que el total.';
    return null;
  }

  Map<String, Object?> _datos(
    Presupuesto p,
    int monto,
    MetodoPago metodo,
    Entrega entrega,
    String referencia,
    EstadoPago estado,
  ) => {
    'clienteId': p.clienteId,
    'folio': p.folio,
    'montoCentavos': monto,
    'totalCentavos': p.totalCentavos,
    'metodo': metodo.valor,
    'entrega': entrega.valor,
    'estado': estado.valor,
    'referencia': referencia.trim(),
    'nota': '',
    'avisadoEn': FieldValue.serverTimestamp(),
  };

  /// El cliente avisa que ya pagó (con liga o transferencia).
  Future<void> avisar(
    Presupuesto p, {
    required int montoCentavos,
    required MetodoPago metodo,
    required Entrega entrega,
    String referencia = '',
  }) async {
    final error = validar(p, montoCentavos);
    if (error != null) throw Fallo(error);
    if (referencia.trim().length > 100) throw const Fallo('La referencia es muy larga.');
    try {
      await _rutas
          .pagos(_n)
          .doc(p.id)
          .set(_datos(p, montoCentavos, metodo, entrega, referencia, EstadoPago.avisado))
          .sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  /// El administrador registra un pago que recibió en la vidriería.
  /// [montoCentavos] es todo lo pagado hasta hoy; si ya había un anticipo
  /// confirmado, va en [anterior] para no perder cuánto fue ni cuándo.
  Future<void> registrar(
    Presupuesto p, {
    required int montoCentavos,
    required MetodoPago metodo,
    required Entrega entrega,
    AvisoPago? anterior,
  }) async {
    final error = validar(p, montoCentavos);
    if (error != null) throw Fallo(error);
    final lote = _rutas.db.batch()
      ..set(_rutas.pagos(_n).doc(p.id), {
        ..._datos(p, montoCentavos, metodo, entrega, anterior?.referencia ?? '', EstadoPago.confirmado),
        'revisadoEn': FieldValue.serverTimestamp(),
        'revisadoPor': _sesion.uid,
        if (anterior != null && anterior.estado == EstadoPago.confirmado) ...{
          'anteriorCentavos': anterior.montoCentavos,
          'anteriorEn': Timestamp.fromDate(anterior.revisadoEn ?? anterior.avisadoEn ?? DateTime.now()),
        },
      });
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'pago',
      coleccion: 'pagos',
      documentoId: p.id,
      despues: 'registrado $montoCentavos',
    );
    await _commit(lote);
  }

  /// El administrador revisa el aviso: confirmado o "no llegó" (con nota).
  Future<void> revisar(AvisoPago a, {required bool llego, String nota = ''}) async {
    if (!llego && nota.trim().isEmpty) throw const Fallo('Escribe qué pasó con el pago.');
    final lote = _rutas.db.batch()
      ..update(_rutas.pagos(_n).doc(a.presupuestoId), {
        'estado': (llego ? EstadoPago.confirmado : EstadoPago.rechazado).valor,
        'nota': llego ? '' : nota.trim(),
        'revisadoEn': FieldValue.serverTimestamp(),
        'revisadoPor': _sesion.uid,
      });
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'pago',
      coleccion: 'pagos',
      documentoId: a.presupuestoId,
      antes: a.estado.valor,
      despues: llego ? 'confirmado' : 'rechazado',
    );
    await _commit(lote);
  }

  Future<void> _commit(WriteBatch lote) async {
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final pagosRepositorioProvider = Provider<PagosRepositorio>(
  (ref) => PagosRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final pagoProvider = StreamProvider.autoDispose.family<AvisoPago?, String>(
  (ref, id) => ref.watch(pagosRepositorioProvider).observar(id),
);

final pagosPorRevisarProvider = StreamProvider<List<AvisoPago>>(
  (ref) => ref.watch(pagosRepositorioProvider).porRevisar(),
);

final pagosTodosProvider = StreamProvider<List<AvisoPago>>((ref) => ref.watch(pagosRepositorioProvider).todos());

/// Pagos de las cotizaciones aceptadas del cliente que tiene la sesión. Parte
/// de SUS cotizaciones: la lista completa del negocio no la puede leer.
final misPagosProvider = StreamProvider<List<AvisoPago>>((ref) {
  final lista = ref.watch(misCotizacionesProvider).value;
  // Todavía cargan: no se dice que "no hay pagos" antes de saberlo.
  if (lista == null) return const Stream.empty();
  final ids = [
    for (final p in lista)
      if (p.estado == EstadoPresupuesto.aceptado) p.id,
  ]..sort();
  return ref.watch(pagosRepositorioProvider).varios(ids);
});

/// El pago de una cotización tomado de la lista del administrador (sin
/// abrir un listener por tarjeta).
final pagoEnListaProvider = Provider.family<AvisoPago?, String>((ref, id) {
  final todos = ref.watch(pagosTodosProvider).value ?? const <AvisoPago>[];
  return todos.where((a) => a.presupuestoId == id).firstOrNull;
});

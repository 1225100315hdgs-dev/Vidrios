import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../configuracion/domain/configuracion_negocio.dart';
import '../domain/presupuesto.dart';
import '../domain/venta.dart';
import '../../../core/firebase/sin_conexion.dart';

class PresupuestosRepositorio {
  PresupuestosRepositorio(this._rutas, this._sesion, {this.esperaFolio = const Duration(seconds: 8)});

  final RutasFs _rutas;
  final Sesion _sesion;

  /// Cuánto se espera la transacción del folio antes de usar uno temporal.
  final Duration esperaFolio;

  String get _n {
    final n = _sesion.negocioId;
    if (n == null) throw const Fallo('Sesión no disponible.');
    return n;
  }

  List<Presupuesto> _mapear(QuerySnapshot<Map<String, dynamic>> s) =>
      s.docs.map((d) => Presupuesto.desdeMapa(d.id, d.data())).toList();

  Stream<List<Presupuesto>> todos() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.presupuestos(_n).orderBy('fecha', descending: true).snapshots().map(_mapear);
  }

  /// Requiere el índice compuesto clienteId + fecha (firestore.indexes.json).
  Stream<List<Presupuesto>> delCliente(String clienteId) => _rutas
      .presupuestos(_n)
      .where('clienteId', isEqualTo: clienteId)
      .orderBy('fecha', descending: true)
      .snapshots()
      .map(_mapear);

  Stream<Presupuesto?> observar(String id) =>
      _rutas.presupuestos(_n).doc(id).snapshots().map((d) => d.exists ? Presupuesto.desdeMapa(d.id, d.data()!) : null);

  CambioEstado _cambio(EstadoPresupuesto e, {String? motivo}) => CambioEstado(
    estado: e,
    fecha: DateTime.now(),
    usuarioNombre: _sesion.nombre ?? _sesion.correo ?? '',
    motivo: motivo,
  );

  /// Guarda un presupuesto NUEVO. El folio consecutivo se asigna con una
  /// transacción sobre configuracion/contadores (dos personas nunca reciben
  /// el mismo). Sin conexión, se guarda con un folio temporal "TMP-…" que se
  /// reemplaza con [asignarFoliosPendientes] al volver la red.
  Future<Presupuesto> crear(Presupuesto p, ConfiguracionNegocio config) async {
    final ref = _rutas.presupuestos(_n).doc();
    final base = p.copyWith(
      id: ref.id,
      estado: EstadoPresupuesto.borrador,
      creadoPor: _sesion.uid,
      creadoPorNombre: _sesion.nombre ?? '',
      actualizadoEn: DateTime.now(),
      historial: [_cambio(EstadoPresupuesto.borrador)],
    );
    try {
      return await _crearConFolio(ref, base, config).timeout(esperaFolio);
    } on TimeoutException {
      return _crearConFolioTemporal(ref, base);
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable') return _crearConFolioTemporal(ref, base);
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<Presupuesto> _crearConFolio(
    DocumentReference<Map<String, dynamic>> ref,
    Presupuesto base,
    ConfiguracionNegocio config,
  ) {
    final contadores = _rutas.contadores(_n);
    return _rutas.db.runTransaction<Presupuesto>((tx) async {
      final c = await tx.get(contadores);
      final siguiente = ((c.data()?['presupuestos'] as num?)?.toInt() ?? 0) + 1;
      final folio = ConfiguracionNegocio.formatoFolio(config.prefijoFolio, base.fecha.year, siguiente);
      final nuevo = base.copyWith(folio: folio, folioTemporal: false);
      tx.set(contadores, {'presupuestos': siguiente}, SetOptions(merge: true));
      tx.set(ref, {...nuevo.aMapa(), 'numeroFolio': siguiente});
      Bitacora.enTransaccion(
        tx,
        _rutas,
        _sesion,
        accion: 'crear',
        coleccion: 'presupuestos',
        documentoId: ref.id,
        despues: '$folio ${nuevo.clienteNombre}',
      );
      return nuevo;
    });
  }

  Future<Presupuesto> _crearConFolioTemporal(DocumentReference<Map<String, dynamic>> ref, Presupuesto base) async {
    final temp = base.copyWith(folio: 'TMP-${ref.id.substring(0, 6).toUpperCase()}', folioTemporal: true);
    // set() sin await de servidor: con la caché sin conexión se confirma al
    // sincronizar. No se espera la confirmación para no bloquear la pantalla.
    unawaited(ref.set(temp.aMapa()).catchError((Object _) {}));
    return temp;
  }

  /// Reemplaza los folios temporales por consecutivos (cuando hay red).
  Future<int> asignarFoliosPendientes(ConfiguracionNegocio config) async {
    if (_sesion.negocioId == null) return 0;
    final s = await _rutas
        .presupuestos(_n)
        .where('folioTemporal', isEqualTo: true)
        .where('creadoPor', isEqualTo: _sesion.uid)
        .get();
    var asignados = 0;
    for (final d in s.docs) {
      final contadores = _rutas.contadores(_n);
      await _rutas.db.runTransaction((tx) async {
        // Pudo recibirlo ya desde otra parte: no se gasta otro número.
        final actual = await tx.get(d.reference);
        if (actual.data()?['folioTemporal'] != true) return;
        final c = await tx.get(contadores);
        final siguiente = ((c.data()?['presupuestos'] as num?)?.toInt() ?? 0) + 1;
        final fecha = Presupuesto.desdeMapa(d.id, d.data()).fecha;
        tx.set(contadores, {'presupuestos': siguiente}, SetOptions(merge: true));
        tx.update(d.reference, {
          'folio': ConfiguracionNegocio.formatoFolio(config.prefijoFolio, fecha.year, siguiente),
          'numeroFolio': siguiente,
          'folioTemporal': false,
        });
      });
      asignados++;
    }
    return asignados;
  }

  /// Guarda cambios de un BORRADOR (las reglas rechazan otros estados).
  Future<void> actualizarBorrador(Presupuesto p) async {
    if (p.estado != EstadoPresupuesto.borrador) {
      throw const Fallo('Solo se pueden editar presupuestos en borrador.');
    }
    final datos = p.copyWith(actualizadoEn: DateTime.now()).aMapa()
      ..remove('folio')
      ..remove('folioTemporal')
      ..remove('historial')
      ..remove('creadoPor')
      ..remove('creadoPorNombre')
      ..remove('estado');
    try {
      await _rutas.presupuestos(_n).doc(p.id).update(datos).sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  /// Borra una cotización en BORRADOR (las reglas rechazan otros estados).
  Future<void> eliminarBorrador(Presupuesto p) async {
    if (p.estado != EstadoPresupuesto.borrador) {
      throw const Fallo(
        'Solo se pueden borrar cotizaciones en borrador. '
        'Las enviadas se cancelan.',
      );
    }
    try {
      await _rutas.presupuestos(_n).doc(p.id).delete().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> cambiarEstado(Presupuesto p, EstadoPresupuesto nuevo, {MotivoRechazo? motivo}) async {
    if (!p.estado.puedeCambiarA(nuevo)) {
      throw Fallo('No se puede pasar de ${p.estado.etiqueta} a ${nuevo.etiqueta}.');
    }
    if (nuevo == EstadoPresupuesto.rechazado && motivo == null) {
      throw const Fallo('Indica el motivo del rechazo.');
    }
    if (p.estado == EstadoPresupuesto.aceptado && !_sesion.esAdmin) {
      throw const Fallo('Solo el administrador puede cancelar un aceptado.');
    }
    final ref = _rutas.presupuestos(_n).doc(p.id);
    try {
      final lote = _rutas.db.batch()
        ..update(ref, {
          'estado': nuevo.valor,
          'historial': FieldValue.arrayUnion([_cambio(nuevo, motivo: motivo?.etiqueta).aMapa()]),
          if (motivo != null) 'motivoRechazo': motivo.valor,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      // Si se cancela un aceptado que ya era venta, la venta se cancela.
      if (p.estado == EstadoPresupuesto.aceptado) {
        final venta = await _rutas.ventas(_n).doc(p.id).get();
        if (venta.exists) {
          lote.update(venta.reference, {
            'estado': EstadoVenta.cancelada.valor,
            'canceladaEn': FieldValue.serverTimestamp(),
          });
        }
      }
      Bitacora.enLote(
        lote,
        _rutas,
        _sesion,
        accion: 'cambio_estado',
        coleccion: 'presupuestos',
        documentoId: p.id,
        antes: p.estado.valor,
        despues: '${nuevo.valor}${motivo != null ? ' (${motivo.etiqueta})' : ''}',
      );
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  /// "Convertir en venta": crea ventas/{presupuestoId} con el total congelado.
  Future<void> convertirEnVenta(Presupuesto p) async {
    if (p.estado != EstadoPresupuesto.aceptado) {
      throw const Fallo('Solo un presupuesto aceptado se convierte en venta.');
    }
    final total = p.totalGuardadoCentavos;
    final ref = _rutas.ventas(_n).doc(p.id);
    try {
      final lote = _rutas.db.batch()
        ..set(ref, {
          'presupuestoId': p.id,
          'folio': p.folio,
          'clienteId': p.clienteId,
          'clienteNombre': p.clienteNombre,
          'totalCentavos': total,
          'pagadoCentavos': 0,
          'saldoCentavos': total,
          'estado': EstadoVenta.registrada.valor,
          'registradoPor': _sesion.uid,
          'fecha': FieldValue.serverTimestamp(),
        });
      Bitacora.enLote(
        lote,
        _rutas,
        _sesion,
        accion: 'venta',
        coleccion: 'ventas',
        documentoId: p.id,
        despues: '${p.folio}: ${Dinero.aTextoPlano(total)}',
      );
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(
        e.code == 'permission-denied'
            ? 'Este presupuesto ya es una venta o no se puede convertir.'
            : Fallo.mensajeFirestore(e.code),
      );
    }
  }

  /// "Duplicar": nuevo borrador con los mismos datos y precios.
  Future<Presupuesto> duplicar(Presupuesto p, ConfiguracionNegocio config) =>
      crear(p.copyWith(fecha: DateTime.now(), historial: const []), config);

  Stream<List<Venta>> ventas() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.ventas(_n).snapshots().map((s) => s.docs.map((d) => Venta.desdeMapa(d.id, d.data())).toList());
  }

  Stream<Venta?> ventaDe(String presupuestoId) =>
      _rutas.ventas(_n).doc(presupuestoId).snapshots().map((d) => d.exists ? Venta.desdeMapa(d.id, d.data()!) : null);
}

final presupuestosRepositorioProvider = Provider<PresupuestosRepositorio>(
  (ref) => PresupuestosRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final presupuestosProvider = StreamProvider<List<Presupuesto>>(
  (ref) => ref.watch(presupuestosRepositorioProvider).todos(),
);

final ventasProvider = StreamProvider<List<Venta>>((ref) => ref.watch(presupuestosRepositorioProvider).ventas());

/// Una cotización en vivo por id (sirve al administrador y al cliente: la
/// lectura de un solo documento la permiten las reglas a ambos).
final presupuestoProvider = StreamProvider.autoDispose.family<Presupuesto?, String>(
  (ref, id) => ref.watch(presupuestosRepositorioProvider).observar(id),
);

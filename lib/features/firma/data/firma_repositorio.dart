import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';

/// Firma de conformidad del cliente para una cotización.
class FirmaCliente {
  const FirmaCliente({required this.presupuestoId, required this.nombre, required this.png, this.fecha});
  final String presupuestoId;
  final String nombre;
  final Uint8List png;
  final DateTime? fecha;

  String get base64 => base64Encode(png);
}

/// negocios/{n}/firmas/{presupuestoId}. Se firma una sola vez; para volver a
/// firmar, el administrador borra la anterior.
class FirmaRepositorio {
  FirmaRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  Stream<FirmaCliente?> observar(String presupuestoId) {
    if (_sesion.negocioId == null) return Stream.value(null);
    return _rutas.firmas(_n).doc(presupuestoId).snapshots().map((d) {
      final m = d.data();
      if (m == null) return null;
      try {
        return FirmaCliente(
          presupuestoId: d.id,
          nombre: Leer.texto(m['nombre']),
          png: base64Decode(Leer.texto(m['base64'])),
          fecha: Fechas.leer(m['fecha']),
        );
      } catch (_) {
        return null;
      }
    });
  }

  Future<FirmaCliente?> leer(String presupuestoId) => observar(presupuestoId).first;

  Future<void> guardar(String presupuestoId, String nombre, Uint8List png) async {
    final b64 = base64Encode(png);
    if (b64.length > 300000) throw const Fallo('La firma es demasiado grande. Inténtalo de nuevo.');
    final lote = _rutas.db.batch()
      ..set(_rutas.firmas(_n).doc(presupuestoId), {
        'nombre': nombre.trim(),
        'base64': b64,
        'fecha': FieldValue.serverTimestamp(),
        'creadoPor': _sesion.uid,
      });
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'firmar',
      coleccion: 'firmas',
      documentoId: presupuestoId,
      despues: nombre,
    );
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(e.code == 'permission-denied' ? 'Esta cotización ya tiene firma.' : Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> borrar(String presupuestoId) async {
    try {
      await _rutas.firmas(_n).doc(presupuestoId).delete().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final firmaRepositorioProvider = Provider<FirmaRepositorio>(
  (ref) => FirmaRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final firmaProvider = StreamProvider.autoDispose.family<FirmaCliente?, String>(
  (ref, id) => ref.watch(firmaRepositorioProvider).observar(id),
);

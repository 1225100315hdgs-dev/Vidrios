import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/trabajo.dart';
import '../../../core/firebase/sin_conexion.dart';

/// Galería de trabajos realizados guardada en Firestore (sin Cloud Storage,
/// que pide el plan Blaze).
class GaleriaRepositorio {
  GaleriaRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  Stream<List<Trabajo>> trabajos({int limite = 60}) {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas
        .trabajos(_n)
        .orderBy('fecha', descending: true)
        .limit(limite)
        .snapshots()
        .map((s) => s.docs.map((d) => Trabajo.desdeMapa(d.id, d.data())).toList());
  }

  /// Fotos completas (Base64) de antes y después.
  Future<(String?, String?)> fotos(String id) async {
    try {
      final r = await Future.wait([
        _rutas.fotoTrabajo(_n, id, 'antes').get(),
        _rutas.fotoTrabajo(_n, id, 'despues').get(),
      ]);
      return (r[0].data()?['base64'] as String?, r[1].data()?['base64'] as String?);
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> crear({
    required String titulo,
    String descripcion = '',
    String clienteNombre = '',
    required FotoPreparada antes,
    required FotoPreparada despues,
  }) async {
    final ref = _rutas.trabajos(_n).doc();
    final lote = _rutas.db.batch()
      ..set(ref, {
        'titulo': titulo.trim(),
        'descripcion': descripcion.trim(),
        'clienteNombre': clienteNombre.trim(),
        'fecha': FieldValue.serverTimestamp(),
        'miniAntes': base64Encode(antes.miniatura),
        'miniDespues': base64Encode(despues.miniatura),
        'creadoPor': _sesion.uid,
        'creadoPorNombre': _sesion.nombre ?? '',
      })
      ..set(_rutas.fotoTrabajo(_n, ref.id, 'antes'), {'base64': base64Encode(antes.completa), 'creadoPor': _sesion.uid})
      ..set(_rutas.fotoTrabajo(_n, ref.id, 'despues'), {
        'base64': base64Encode(despues.completa),
        'creadoPor': _sesion.uid,
      });
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'crear',
      coleccion: 'trabajos',
      documentoId: ref.id,
      despues: titulo,
    );
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> eliminar(Trabajo t) async {
    final lote = _rutas.db.batch()
      ..delete(_rutas.fotoTrabajo(_n, t.id, 'antes'))
      ..delete(_rutas.fotoTrabajo(_n, t.id, 'despues'))
      ..delete(_rutas.trabajos(_n).doc(t.id));
    Bitacora.enLote(
      lote,
      _rutas,
      _sesion,
      accion: 'eliminar',
      coleccion: 'trabajos',
      documentoId: t.id,
      antes: t.titulo,
    );
    try {
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final galeriaRepositorioProvider = Provider<GaleriaRepositorio>(
  (ref) => GaleriaRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final trabajosProvider = StreamProvider.autoDispose<List<Trabajo>>(
  (ref) => ref.watch(galeriaRepositorioProvider).trabajos(),
);

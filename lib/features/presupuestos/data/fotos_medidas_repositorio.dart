import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/procesador_foto.dart';

/// Fotos de las medidas tomadas en obra (el hueco con la cinta métrica, el
/// croquis a mano…). Se guardan en Firestore sin Cloud Storage:
/// fotosMedidas/{id} lleva la miniatura y fotosMedidas/{id}/completa/foto la
/// foto completa. No dependen del presupuesto: así se pueden tomar aunque la
/// cotización todavía no esté guardada ni haya internet.
class FotosMedidasRepositorio {
  FotosMedidasRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n => _sesion.negocioId!;

  /// Guarda la foto y devuelve su id. Sin conexión, Firestore la deja en el
  /// teléfono y la sube después (no se espera más de 8 s la confirmación).
  Future<String> guardar(FotoPreparada foto) async {
    final ref = _rutas.fotosMedidas(_n).doc();
    final lote = _rutas.db.batch()
      ..set(ref, {
        'miniatura': base64Encode(foto.miniatura),
        'creadoPor': _sesion.uid,
        'fecha': FieldValue.serverTimestamp(),
      })
      ..set(_rutas.fotoMedidaCompleta(_n, ref.id),
          {'base64': base64Encode(foto.completa), 'creadoPor': _sesion.uid});
    try {
      await lote.commit().timeout(const Duration(seconds: 8));
    } on TimeoutException {
      // Queda pendiente en la caché local.
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
    return ref.id;
  }

  Future<String?> miniatura(String id) async {
    final d = await _rutas.fotosMedidas(_n).doc(id).get();
    return d.data()?['miniatura'] as String?;
  }

  Future<String?> completa(String id) async {
    final d = await _rutas.fotoMedidaCompleta(_n, id).get();
    return d.data()?['base64'] as String?;
  }
}

final fotosMedidasRepositorioProvider = Provider<FotosMedidasRepositorio>((ref) =>
    FotosMedidasRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

final miniaturaMedidaProvider = FutureProvider.family<String?, String>(
    (ref, id) => ref.watch(fotosMedidasRepositorioProvider).miniatura(id));

final fotoMedidaCompletaProvider = FutureProvider.autoDispose.family<String?, String>(
    (ref, id) => ref.watch(fotosMedidasRepositorioProvider).completa(id));

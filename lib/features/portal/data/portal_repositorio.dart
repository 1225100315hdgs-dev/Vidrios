import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../../cobros/domain/cobro.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../trabajo/domain/seguimiento.dart';
import '../domain/portal.dart';

/// Enlaces públicos de cotizaciones (colección publicos/{token}).
class PortalRepositorio {
  PortalRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  Query<Map<String, dynamic>> _de(String presupuestoId) => _rutas.publicos
      .where('negocioId', isEqualTo: _sesion.negocioId)
      .where('presupuestoId', isEqualTo: presupuestoId)
      .limit(1);

  Stream<EnlacePublico?> observar(String presupuestoId) {
    if (_sesion.negocioId == null) return Stream.value(null);
    return _de(presupuestoId)
        .snapshots()
        .map((s) => s.docs.isEmpty ? null : EnlacePublico.desdeMapa(s.docs.first.id, s.docs.first.data()));
  }

  /// Crea el enlace (o actualiza sus datos si ya existe) y devuelve su URL.
  Future<String> publicar({
    required Presupuesto p,
    required String negocioNombre,
    required String negocioTelefono,
    required EtapaTrabajo etapa,
    DatosCobro? cobro,
  }) async {
    final n = _sesion.negocioId;
    if (n == null) throw const Fallo('No hay negocio activo.');
    final datos = Portal.datos(
      p: p,
      negocioId: n,
      negocioNombre: negocioNombre,
      negocioTelefono: negocioTelefono,
      etapa: etapa,
      cobro: cobro,
      aFecha: Timestamp.fromDate,
      ahoraServidor: FieldValue.serverTimestamp(),
    );
    try {
      final existente = await _de(p.id).get();
      if (existente.docs.isNotEmpty) {
        final doc = existente.docs.first;
        await doc.reference.update(datos).timeout(const Duration(seconds: 8));
        return Portal.url(doc.id);
      }
      final token = Portal.nuevoToken();
      await _rutas.publicos
          .doc(token)
          .set({...datos, 'respuesta': RespuestaCliente.pendiente.valor})
          .timeout(const Duration(seconds: 8));
      return Portal.url(token);
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    } on Exception {
      throw const Fallo('Se necesita internet para crear el enlace del cliente.');
    }
  }

  /// Mantiene al día la etapa en la página del cliente (si hay enlace).
  Future<void> actualizarEtapa(String presupuestoId, EtapaTrabajo etapa) async {
    if (_sesion.negocioId == null) return;
    try {
      final s = await _de(presupuestoId).get();
      for (final d in s.docs) {
        await d.reference.update({
          'etapa': etapa.valor,
          'estado': EstadoPresupuesto.aceptado.valor,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {
      // Sin internet: se actualiza la próxima vez que se comparta el enlace.
    }
  }

  Future<void> eliminar(EnlacePublico e) async {
    try {
      await _rutas.publicos.doc(e.token).delete().sinEsperarServidor();
    } on FirebaseException catch (err) {
      throw Fallo(Fallo.mensajeFirestore(err.code));
    }
  }
}

final portalRepositorioProvider = Provider<PortalRepositorio>(
  (ref) => PortalRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

final enlacePublicoProvider = StreamProvider.autoDispose.family<EnlacePublico?, String>(
  (ref, id) => ref.watch(portalRepositorioProvider).observar(id),
);

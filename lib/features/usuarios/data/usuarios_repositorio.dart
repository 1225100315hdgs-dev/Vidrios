import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/usuario.dart';

/// Gestión de usuarios del negocio (solo administrador).
class UsuariosRepositorio {
  UsuariosRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n {
    final n = _sesion.negocioId;
    if (n == null) throw const Fallo('Sesión no disponible.');
    return n;
  }

  Stream<List<UsuarioNegocio>> usuarios() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.usuarios(_n).orderBy('nombre').snapshots().map((s) => s.docs
        .map((d) => UsuarioNegocio.desdeMapa(d.id, d.data()))
        .toList());
  }

  Stream<List<Invitacion>> invitacionesPendientes() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.invitaciones
        .where('negocioId', isEqualTo: _n)
        .snapshots()
        .map((s) => s.docs
            .map((d) => Invitacion.desdeMapa(d.id, d.data()))
            .where((i) => !i.usado)
            .toList()
          ..sort((a, b) => b.vence.compareTo(a.vence)));
  }

  /// Crea un código de 6 caracteres que vence en [dias] días.
  Future<Invitacion> invitar({
    required Rol rol,
    required String negocioNombre,
    int dias = 7,
  }) async {
    final vence = DateTime.now().add(Duration(days: dias));
    // Reintenta si por azar el código ya existe.
    for (var intento = 0; intento < 5; intento++) {
      final codigo = Invitacion.generarCodigo();
      final ref = _rutas.invitacion(codigo);
      try {
        await _rutas.db.runTransaction((tx) async {
          final actual = await tx.get(ref);
          if (actual.exists) throw const Fallo('repetido');
          tx.set(ref, {
            'negocioId': _n,
            'negocioNombre': negocioNombre,
            'rol': rol.valor,
            'vence': Timestamp.fromDate(vence),
            'usado': false,
            'creadoPor': _sesion.uid,
            'creadoEn': FieldValue.serverTimestamp(),
          });
        });
        return Invitacion(
          codigo: codigo,
          negocioId: _n,
          negocioNombre: negocioNombre,
          rol: rol,
          vence: vence,
          usado: false,
        );
      } on Fallo catch (e) {
        if (e.mensaje != 'repetido') rethrow;
      } on FirebaseException catch (e) {
        throw Fallo(Fallo.mensajeFirestore(e.code));
      }
    }
    throw const Fallo('No se pudo generar un código. Inténtalo de nuevo.');
  }

  Future<void> cancelarInvitacion(String codigo) async {
    try {
      await _rutas.invitacion(codigo).delete();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> cambiarRolYEstado(UsuarioNegocio u,
      {required Rol rol, required bool activo}) async {
    if (u.uid == _sesion.uid &&
        (rol != Rol.administrador || !activo)) {
      throw const Fallo(
          'No puedes quitarte el rol de administrador ni desactivarte.');
    }
    try {
      final lote = _rutas.db.batch()
        ..update(_rutas.usuarios(_n).doc(u.uid), {'rol': rol.valor, 'activo': activo})
        ..update(_rutas.miembro(u.uid), {'rol': rol.valor});
      Bitacora.enLote(lote, _rutas, _sesion,
          accion: 'usuario',
          coleccion: 'usuarios',
          documentoId: u.uid,
          antes: '${u.rol.valor}, activo=${u.activo}',
          despues: '${rol.valor}, activo=$activo');
      await lote.commit();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final usuariosRepositorioProvider = Provider<UsuariosRepositorio>((ref) =>
    UsuariosRepositorio(
        ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

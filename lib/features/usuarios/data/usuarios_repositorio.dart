import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../domain/usuario.dart';

/// Gestión de usuarios del negocio (solo administrador): socios
/// administradores y clientes con cuenta.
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
    return _rutas
        .usuarios(_n)
        .orderBy('nombre')
        .snapshots()
        .map((s) => s.docs.map((d) => UsuarioNegocio.desdeMapa(d.id, d.data())).toList());
  }

  Stream<List<Invitacion>> invitacionesPendientes() {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.invitaciones
        .where('negocioId', isEqualTo: _n)
        .snapshots()
        .map(
          (s) =>
              s.docs.map((d) => Invitacion.desdeMapa(d.id, d.data())).where((i) => !i.usado).toList()
                ..sort((a, b) => b.vence.compareTo(a.vence)),
        );
  }

  /// Crea un código de 8 caracteres que vence en [dias] días. Para un
  /// cliente, [clienteId] vincula la cuenta con su ficha.
  Future<Invitacion> invitar({
    required Rol rol,
    required String negocioNombre,
    String? clienteId,
    String? clienteNombre,
    int dias = 7,
  }) async {
    if (rol == Rol.cliente && (clienteId == null || clienteId.isEmpty)) {
      throw const Fallo('Elige a qué cliente invitas.');
    }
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
            if (rol == Rol.cliente) 'clienteId': clienteId,
            if (rol == Rol.cliente) 'clienteNombre': clienteNombre ?? '',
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
          clienteId: rol == Rol.cliente ? clienteId : null,
          clienteNombre: rol == Rol.cliente ? clienteNombre : null,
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
      await _rutas.invitacion(codigo).delete().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  /// Activa o desactiva la cuenta de otro usuario (el rol no se cambia:
  /// un cliente nunca pasa a administrador ni al revés).
  Future<void> cambiarActivo(UsuarioNegocio u, {required bool activo}) async {
    if (u.uid == _sesion.uid) {
      throw const Fallo('No puedes desactivar tu propia cuenta.');
    }
    try {
      final lote = _rutas.db.batch()..update(_rutas.usuarios(_n).doc(u.uid), {'activo': activo});
      Bitacora.enLote(
        lote,
        _rutas,
        _sesion,
        accion: 'usuario',
        coleccion: 'usuarios',
        documentoId: u.uid,
        antes: 'activo=${u.activo}',
        despues: 'activo=$activo',
      );
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }
}

final usuariosRepositorioProvider = Provider<UsuariosRepositorio>(
  (ref) => UsuariosRepositorio(ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)),
);

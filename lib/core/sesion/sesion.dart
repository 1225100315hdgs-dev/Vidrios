import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/modo_demo.dart';
import '../firebase/rutas_firestore.dart';
import '../preferencias/preferencias.dart';
import '../utilidades/flujos.dart';

/// Rol del usuario dentro de su negocio.
/// - administrador: la vidriería (todo).
/// - cliente: una persona a la que la vidriería invitó; solo ve SUS
///   cotizaciones, las acepta o rechaza, firma y sigue su trabajo.
enum Rol {
  administrador('admin', 'Administrador'),
  cliente('cliente', 'Cliente');

  const Rol(this.valor, this.etiqueta);

  /// Valor guardado en Firestore (negocios/{id}/usuarios/{uid}.rol).
  final String valor;
  final String etiqueta;

  static Rol? desde(String? v) {
    for (final r in Rol.values) {
      if (r.valor == v) return r;
    }
    return null;
  }
}

/// En qué punto está la sesión. El router decide la pantalla con esto.
enum EstadoSesion {
  cargando,
  sinSesion,
  correoNoVerificado,
  sinNegocio,
  inactivo,
  activa,
}

/// Instantánea inmutable de la sesión.
class Sesion {
  const Sesion({
    required this.estado,
    this.uid,
    this.correo,
    this.nombre,
    this.negocioId,
    this.rol,
    this.clienteId,
  });

  static const Sesion cargando = Sesion(estado: EstadoSesion.cargando);
  static const Sesion sinSesion = Sesion(estado: EstadoSesion.sinSesion);

  final EstadoSesion estado;
  final String? uid;
  final String? correo;
  final String? nombre;
  final String? negocioId;
  final Rol? rol;

  /// Para el rol cliente: su ficha en negocios/{n}/clientes/{clienteId}.
  final String? clienteId;

  bool get activa => estado == EstadoSesion.activa;
  bool get esAdmin => activa && rol == Rol.administrador;
  bool get esCliente => activa && rol == Rol.cliente && clienteId != null;

  @override
  bool operator ==(Object other) =>
      other is Sesion &&
      other.estado == estado &&
      other.uid == uid &&
      other.correo == correo &&
      other.nombre == nombre &&
      other.negocioId == negocioId &&
      other.rol == rol &&
      other.clienteId == clienteId;

  @override
  int get hashCode =>
      Object.hash(estado, uid, correo, nombre, negocioId, rol, clienteId);

  @override
  String toString() =>
      'Sesion($estado, uid: $uid, negocio: $negocioId, rol: $rol)';
}

/// Acceso a FirebaseAuth (se reemplaza en pruebas).
final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

/// Sesión actual:
/// 1. Firebase Auth: ¿hay usuario? ¿verificó su correo?
/// 2. miembros/{uid}: ¿a qué negocio pertenece?
/// 3. negocios/{negocioId}/usuarios/{uid}: rol y si está activo.
/// Escucha los tres en tiempo real: si el administrador desactiva a un
/// cliente, su app sale a "Cuenta desactivada" de inmediato.
final sesionProvider = StreamProvider<Sesion>((ref) async* {
  // Modo demostración: administrador de una vidriería de ejemplo, sin Auth.
  if (ref.watch(modoDemoProvider)) {
    yield sesionDemo;
    return;
  }
  await ref.watch(arranqueProvider.future);
  final auth = ref.watch(firebaseAuthProvider);
  final rutas = ref.watch(rutasFsProvider);
  yield* cambiarFlujo<User?, Sesion>(
    auth.userChanges(),
    (u) => flujoSesion(
      uid: u?.uid,
      correo: u?.email,
      correoVerificado: u?.emailVerified ?? false,
      rutas: rutas,
    ),
  );
});

/// Lógica de sesión separada de FirebaseAuth para probarla con Firestore
/// falso (test/core/sesion_test.dart).
Stream<Sesion> flujoSesion({
  required String? uid,
  required String? correo,
  required bool correoVerificado,
  required RutasFs rutas,
}) {
  if (uid == null) return Stream.value(Sesion.sinSesion);
  if (!correoVerificado) {
    return Stream.value(
        Sesion(estado: EstadoSesion.correoNoVerificado, uid: uid, correo: correo));
  }
  final sinNegocio =
      Sesion(estado: EstadoSesion.sinNegocio, uid: uid, correo: correo);

  return _conRespaldo(
    cambiarFlujo<DocumentSnapshot<Map<String, dynamic>>, Sesion>(
      rutas.miembro(uid).snapshots(),
      (m) {
        final negocioId = m.data()?['negocioId'];
        if (!m.exists || negocioId is! String || negocioId.isEmpty) {
          return Stream.value(sinNegocio);
        }
        return rutas.usuarios(negocioId).doc(uid).snapshots().map((p) {
          final d = p.data();
          final rol = Rol.desde(d?['rol'] as String?);
          final base = Sesion(
            estado: EstadoSesion.inactivo,
            uid: uid,
            correo: correo,
            nombre: d?['nombre'] as String?,
            negocioId: negocioId,
            rol: rol,
            clienteId: d?['clienteId'] as String?,
          );
          if (d == null || rol == null || d['activo'] != true) return base;
          // Un cliente sin ficha vinculada no puede ver nada: queda inactivo.
          if (rol == Rol.cliente && base.clienteId == null) return base;
          return Sesion(
            estado: EstadoSesion.activa,
            uid: uid,
            correo: correo,
            nombre: base.nombre,
            negocioId: negocioId,
            rol: rol,
            clienteId: base.clienteId,
          );
        });
      },
    ),
    sinNegocio,
  );
}

/// Si Firestore niega la lectura (p. ej. el negocio se eliminó), la sesión
/// cae a "sin negocio" en lugar de quedarse cargando para siempre.
Stream<Sesion> _conRespaldo(Stream<Sesion> s, Sesion respaldo) =>
    s.transform(StreamTransformer<Sesion, Sesion>.fromHandlers(
      handleError: (error, stack, sink) => sink.add(respaldo),
    ));

/// Sesión actual sin AsyncValue (Sesion.cargando mientras se resuelve).
/// Los repositorios la usan para saber el negocio y el usuario.
final sesionActualProvider = Provider<Sesion>(
  (ref) => ref.watch(sesionProvider).value ?? Sesion.cargando,
);

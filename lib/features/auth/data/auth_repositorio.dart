import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/firebase/sin_conexion.dart';
import '../../../core/sesion/sesion.dart';
import '../../configuracion/domain/configuracion_negocio.dart';
import '../../usuarios/domain/usuario.dart';

/// Versión vigente del Aviso de privacidad y los Términos. Si cambian, sube
/// esta versión: queda registrada con la fecha en que cada usuario aceptó.
const String versionDocumentosLegales = '2026-12';

class AuthRepositorio {
  AuthRepositorio(this._auth, this._rutas);

  final FirebaseAuth _auth;
  final RutasFs _rutas;

  User get _usuario {
    final u = _auth.currentUser;
    if (u == null) throw const Fallo('Inicia sesión de nuevo.');
    return u;
  }

  Map<String, dynamic> get _aceptacion => {
    'aceptoLegalesVersion': versionDocumentosLegales,
    'aceptoLegalesEn': FieldValue.serverTimestamp(),
  };

  Future<T> _proteger<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      throw Fallo(Fallo.mensajeAuth(e.code));
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    } on TimeoutException catch (e) {
      throw Fallo(Fallo.mensajeDe(e));
    }
  }

  /// Crear o eliminar una cuenta se hace en el servidor, no en la copia del
  /// teléfono: si se va el internet a medias se dice, en vez de esperar para
  /// siempre o de dar por borrado lo que sigue allá.
  static const _espera = Duration(seconds: 30);
  static const _delServidor = GetOptions(source: Source.server);

  Future<void> iniciarSesion(String correo, String contrasena) =>
      _proteger(() => _auth.signInWithEmailAndPassword(email: correo.trim(), password: contrasena));

  Future<void> recuperarContrasena(String correo) => _proteger(() async {
    await _auth.setLanguageCode('es');
    await _auth.sendPasswordResetEmail(email: correo.trim());
  });

  Future<void> cerrarSesion() => _auth.signOut();

  /// "Crear cuenta de mi vidriería": quien se registra queda como
  /// administrador de un negocio nuevo. Después debe verificar su correo.
  Future<void> registrarNegocio({
    required String negocioNombre,
    required String nombre,
    required String correo,
    required String contrasena,
  }) => _proteger(() async {
    await _auth.setLanguageCode('es');
    final cred = await _auth.createUserWithEmailAndPassword(email: correo.trim(), password: contrasena);
    await cred.user!.updateDisplayName(nombre.trim());
    await crearNegocioParaUsuarioActual(negocioNombre: negocioNombre, nombre: nombre);
    await cred.user!.sendEmailVerification();
  });

  /// Crea el negocio para un usuario que ya inició sesión y no tiene uno.
  Future<void> crearNegocioParaUsuarioActual({required String negocioNombre, required String nombre}) =>
      _proteger(() async {
        final u = _usuario;
        final negocioRef = _rutas.negocios.doc();
        final n = negocioRef.id;
        final lote = _rutas.db.batch()
          ..set(negocioRef, {
            'nombre': negocioNombre.trim(),
            'duenoUid': u.uid,
            'plan': 'gratis',
            'eliminando': false,
            'creadoEn': FieldValue.serverTimestamp(),
          })
          ..set(_rutas.miembro(u.uid), {
            'negocioId': n,
            'rol': Rol.administrador.valor,
            'creadoEn': FieldValue.serverTimestamp(),
          })
          ..set(_rutas.usuarios(n).doc(u.uid), {
            'nombre': nombre.trim(),
            'correo': u.email ?? '',
            'rol': Rol.administrador.valor,
            'activo': true,
            'creadoEn': FieldValue.serverTimestamp(),
            ..._aceptacion,
          })
          ..set(_rutas.configuracion(n), ConfiguracionNegocio(nombre: negocioNombre.trim()).aMapa());
        await lote.commit().timeout(_espera);
      });

  /// "Tengo un código": crea la cuenta (cliente o socio) y la une al negocio.
  Future<void> crearCuentaConCodigo({
    required String codigo,
    required String nombre,
    required String correo,
    required String contrasena,
  }) => _proteger(() async {
    await _auth.setLanguageCode('es');
    final cred = await _auth.createUserWithEmailAndPassword(email: correo.trim(), password: contrasena);
    await cred.user!.updateDisplayName(nombre.trim());
    try {
      await unirseConCodigo(codigo: codigo, nombre: nombre);
    } finally {
      // Aunque el código falle, la cuenta queda creada: el usuario podrá
      // escribir otro código desde "Cuenta sin vidriería".
      await cred.user!.sendEmailVerification();
    }
  });

  /// Une al usuario actual a un negocio con un código de invitación.
  Future<void> unirseConCodigo({required String codigo, required String nombre}) => _proteger(() async {
    final u = _usuario;
    final cod = Invitacion.normalizar(codigo);
    if (!Invitacion.formatoValido(cod)) {
      throw const Fallo('El código debe tener 8 letras o números.');
    }
    final doc = await _rutas.invitacion(cod).get();
    if (!doc.exists) throw const Fallo('El código no existe.');
    final inv = Invitacion.desdeMapa(cod, doc.data()!);
    if (inv.usado) throw const Fallo('Este código ya se usó.');
    if (!inv.vigente()) {
      throw const Fallo('Este código ya venció. Pide uno nuevo.');
    }

    final lote = _rutas.db.batch()
      ..update(_rutas.invitacion(cod), {'usado': true, 'usadoPor': u.uid, 'usadoEn': FieldValue.serverTimestamp()})
      ..set(_rutas.miembro(u.uid), {
        'negocioId': inv.negocioId,
        'rol': inv.rol.valor,
        'codigo': cod,
        if (inv.clienteId != null) 'clienteId': inv.clienteId,
        'creadoEn': FieldValue.serverTimestamp(),
      })
      ..set(_rutas.usuarios(inv.negocioId).doc(u.uid), {
        'nombre': nombre.trim(),
        'correo': u.email ?? '',
        'rol': inv.rol.valor,
        if (inv.clienteId != null) 'clienteId': inv.clienteId,
        'activo': true,
        'creadoEn': FieldValue.serverTimestamp(),
        ..._aceptacion,
      });
    await lote.commit().timeout(_espera);
  });

  Future<void> reenviarVerificacion() => _proteger(() async {
    await _auth.setLanguageCode('es');
    await _usuario.sendEmailVerification();
  });

  /// Vuelve a leer la cuenta y renueva el token para que las reglas de
  /// Firestore vean el correo como verificado. Devuelve si ya lo está.
  Future<bool> comprobarVerificacion() => _proteger(() async {
    final u = _usuario;
    await u.reload();
    final actual = _auth.currentUser;
    if (actual != null && actual.emailVerified) {
      await actual.getIdToken(true);
      return true;
    }
    return false;
  });

  Future<void> reautenticar(String contrasena) => _proteger(() async {
    final u = _usuario;
    final cred = EmailAuthProvider.credential(email: u.email ?? '', password: contrasena);
    await u.reauthenticateWithCredential(cred);
  });

  Future<void> actualizarMiNombre(Sesion s, String nombre) => _proteger(() async {
    await _usuario.updateDisplayName(nombre.trim());
    await _rutas.usuarios(s.negocioId!).doc(s.uid).update({'nombre': nombre.trim()}).sinEsperarServidor();
  });

  /// ¿Es quien registró la vidriería? Al eliminar su cuenta se borra todo; un
  /// socio o un cliente solo borra la suya.
  Future<bool> esDueno(Sesion s) async {
    if (s.negocioId == null || !s.esAdmin) return false;
    final d = await _rutas.negocio(s.negocioId!).get();
    return d.data()?['duenoUid'] == s.uid;
  }

  /// Elimina la cuenta. Si es el dueño, borra TODO el negocio.
  /// [alAvanzar] informa el progreso para mostrarlo en pantalla.
  Future<void> eliminarCuenta({
    required String contrasena,
    required Sesion sesion,
    void Function(String paso)? alAvanzar,
  }) => _proteger(() async {
    await reautenticar(contrasena);
    final u = _usuario;
    final n = sesion.negocioId;

    if (n != null) {
      final negocio = await _rutas.negocio(n).get(_delServidor).timeout(_espera);
      final esDueno = negocio.data()?['duenoUid'] == u.uid;
      if (esDueno) {
        await _borrarNegocio(n, u.uid, alAvanzar);
      } else {
        alAvanzar?.call('Saliendo de la vidriería…');
        // Juntos: si se borraran por separado, la app alcanzaría a mostrar
        // "Cuenta desactivada" entre uno y otro.
        final lote = _rutas.db.batch()
          ..delete(_rutas.usuarios(n).doc(u.uid))
          ..delete(_rutas.miembro(u.uid));
        await lote.commit().timeout(_espera);
      }
    } else {
      // Cuenta sin negocio: puede tener solo su miembro huérfano.
      final m = await _rutas.miembro(u.uid).get(_delServidor).timeout(_espera);
      if (m.exists) await _rutas.miembro(u.uid).delete().timeout(_espera);
    }
    alAvanzar?.call('Eliminando tu cuenta…');
    await u.delete();
  });

  Future<void> _borrarNegocio(String n, String uid, void Function(String)? alAvanzar) async {
    await _rutas.negocio(n).update({'eliminando': true}).timeout(_espera);

    Future<void> borrarTodo(
      Query<Map<String, dynamic>> q, [
      Future<void> Function(DocumentReference<Map<String, dynamic>>)? antes,
    ]) async {
      while (true) {
        final s = await q.limit(200).get(_delServidor).timeout(_espera);
        if (s.docs.isEmpty) return;
        final lote = _rutas.db.batch();
        for (final d in s.docs) {
          if (antes != null) await antes(d.reference);
          lote.delete(d.reference);
        }
        await lote.commit().timeout(_espera);
      }
    }

    alAvanzar?.call('Borrando presupuestos, ventas y pagos…');
    await borrarTodo(_rutas.pagos(n));
    await borrarTodo(_rutas.presupuestos(n));
    await borrarTodo(_rutas.ventas(n));
    alAvanzar?.call('Borrando clientes…');
    await borrarTodo(_rutas.clientes(n));
    alAvanzar?.call('Borrando catálogo…');
    await borrarTodo(_rutas.materiales(n), (ref) async {
      await ref.collection('privado').doc('costos').delete().timeout(_espera);
      final hist = await ref.collection('historialPrecios').get(_delServidor).timeout(_espera);
      for (final h in hist.docs) {
        await h.reference.delete().timeout(_espera);
      }
    });
    await borrarTodo(_rutas.accesorios(n));
    alAvanzar?.call('Borrando galería de trabajos…');
    await borrarTodo(_rutas.trabajos(n), (ref) async {
      await ref.collection('fotos').doc('antes').delete().timeout(_espera);
      await ref.collection('fotos').doc('despues').delete().timeout(_espera);
    });
    await borrarTodo(_rutas.fotosMedidas(n), (ref) async {
      await ref.collection('completa').doc('foto').delete().timeout(_espera);
    });
    alAvanzar?.call('Borrando agenda, seguimiento y puntos…');
    await borrarTodo(_rutas.seguimiento(n));
    await borrarTodo(_rutas.visitas(n));
    await borrarTodo(_rutas.puntos(n));
    await borrarTodo(_rutas.inventario(n));
    await borrarTodo(_rutas.firmas(n));
    await borrarTodo(_rutas.publicos.where('negocioId', isEqualTo: n));
    alAvanzar?.call('Borrando configuración y bitácora…');
    await borrarTodo(_rutas.negocio(n).collection('configuracion'));
    await borrarTodo(_rutas.bitacora(n));
    alAvanzar?.call('Quitando a los demás usuarios…');
    await borrarTodo(_rutas.invitaciones.where('negocioId', isEqualTo: n));
    final miembros = await _rutas.miembros.where('negocioId', isEqualTo: n).get(_delServidor).timeout(_espera);
    for (final m in miembros.docs) {
      if (m.id == uid) continue;
      await _rutas.usuarios(n).doc(m.id).delete().timeout(_espera);
      await m.reference.delete().timeout(_espera);
    }
    // Al final y juntos, lo que identifica al dueño: hasta aquí las reglas lo
    // siguen reconociendo como administrador.
    final ultimo = _rutas.db.batch()
      ..delete(_rutas.usuarios(n).doc(uid))
      ..delete(_rutas.negocio(n))
      ..delete(_rutas.miembro(uid));
    await ultimo.commit().timeout(_espera);
  }
}

final authRepositorioProvider = Provider<AuthRepositorio>(
  (ref) => AuthRepositorio(ref.watch(firebaseAuthProvider), ref.watch(rutasFsProvider)),
);

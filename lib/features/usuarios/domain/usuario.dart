import 'dart:math';

import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';

/// Perfil del usuario dentro de su negocio: negocios/{n}/usuarios/{uid}.
class UsuarioNegocio {
  const UsuarioNegocio({
    required this.uid,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.activo,
    required this.creadoEn,
  });

  final String uid;
  final String nombre;
  final String correo;
  final Rol rol;
  final bool activo;
  final DateTime creadoEn;

  factory UsuarioNegocio.desdeMapa(String uid, Map<String, dynamic> m) =>
      UsuarioNegocio(
        uid: uid,
        nombre: Leer.texto(m['nombre']),
        correo: Leer.texto(m['correo']),
        rol: Rol.desde(m['rol'] as String?) ?? Rol.empleado,
        activo: Leer.booleano(m['activo']),
        creadoEn: Fechas.leerOAhora(m['creadoEn']),
      );
}

/// Invitación de 6 caracteres: invitaciones/{codigo}.
class Invitacion {
  const Invitacion({
    required this.codigo,
    required this.negocioId,
    required this.negocioNombre,
    required this.rol,
    required this.vence,
    required this.usado,
    this.usadoPor,
  });

  final String codigo;
  final String negocioId;
  final String negocioNombre;
  final Rol rol;
  final DateTime vence;
  final bool usado;
  final String? usadoPor;

  bool vigente([DateTime? ahora]) =>
      !usado && (ahora ?? DateTime.now()).isBefore(vence);

  factory Invitacion.desdeMapa(String codigo, Map<String, dynamic> m) =>
      Invitacion(
        codigo: codigo,
        negocioId: Leer.texto(m['negocioId']),
        negocioNombre: Leer.texto(m['negocioNombre']),
        rol: Rol.desde(m['rol'] as String?) ?? Rol.empleado,
        vence: Fechas.leerOAhora(m['vence']),
        usado: Leer.booleano(m['usado']),
        usadoPor: Leer.textoONulo(m['usadoPor']),
      );

  /// Sin letras que se confunden (0/O, 1/I/L).
  static const alfabeto = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static String generarCodigo([Random? azar]) {
    final r = azar ?? Random.secure();
    return List.generate(6, (_) => alfabeto[r.nextInt(alfabeto.length)]).join();
  }

  static String normalizar(String codigo) =>
      codigo.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  static bool formatoValido(String codigo) =>
      RegExp('^[$alfabeto]{6}\$').hasMatch(normalizar(codigo));
}

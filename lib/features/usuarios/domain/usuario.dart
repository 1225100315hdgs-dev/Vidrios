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
    this.clienteId,
  });

  final String uid;
  final String nombre;
  final String correo;
  final Rol rol;
  final bool activo;
  final DateTime creadoEn;

  /// Para el rol cliente: su ficha de cliente.
  final String? clienteId;

  factory UsuarioNegocio.desdeMapa(String uid, Map<String, dynamic> m) =>
      UsuarioNegocio(
        uid: uid,
        nombre: Leer.texto(m['nombre']),
        correo: Leer.texto(m['correo']),
        // Un rol desconocido se trata como cliente (el de menos permisos).
        rol: Rol.desde(m['rol'] as String?) ?? Rol.cliente,
        activo: Leer.booleano(m['activo']),
        creadoEn: Fechas.leerOAhora(m['creadoEn']),
        clienteId: Leer.textoONulo(m['clienteId']),
      );
}

/// Invitación de 8 caracteres (antes 6): invitaciones/{codigo}.
class Invitacion {
  const Invitacion({
    required this.codigo,
    required this.negocioId,
    required this.negocioNombre,
    required this.rol,
    required this.vence,
    required this.usado,
    this.usadoPor,
    this.clienteId,
    this.clienteNombre,
  });

  final String codigo;
  final String negocioId;
  final String negocioNombre;
  final Rol rol;
  final DateTime vence;
  final bool usado;
  final String? usadoPor;

  /// Invitación de cliente: a qué ficha de cliente queda vinculada la cuenta.
  final String? clienteId;
  final String? clienteNombre;

  bool vigente([DateTime? ahora]) =>
      !usado && (ahora ?? DateTime.now()).isBefore(vence);

  factory Invitacion.desdeMapa(String codigo, Map<String, dynamic> m) =>
      Invitacion(
        codigo: codigo,
        negocioId: Leer.texto(m['negocioId']),
        negocioNombre: Leer.texto(m['negocioNombre']),
        rol: Rol.desde(m['rol'] as String?) ?? Rol.cliente,
        vence: Fechas.leerOAhora(m['vence']),
        usado: Leer.booleano(m['usado']),
        usadoPor: Leer.textoONulo(m['usadoPor']),
        clienteId: Leer.textoONulo(m['clienteId']),
        clienteNombre: Leer.textoONulo(m['clienteNombre']),
      );

  /// Sin letras que se confunden (0/O, 1/I/L).
  static const alfabeto = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  /// Largo de los códigos nuevos: 8 caracteres (≈ 850 mil millones de
  /// combinaciones) para que no se puedan adivinar probando.
  static const largo = 8;

  static String generarCodigo([Random? azar]) {
    final r = azar ?? Random.secure();
    return List.generate(largo, (_) => alfabeto[r.nextInt(alfabeto.length)]).join();
  }

  static String normalizar(String codigo) =>
      codigo.trim().toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  /// Acepta los códigos nuevos (8) y los que ya se repartieron (6).
  static bool formatoValido(String codigo) =>
      RegExp('^([$alfabeto]{6}|[$alfabeto]{8})\$').hasMatch(normalizar(codigo));
}

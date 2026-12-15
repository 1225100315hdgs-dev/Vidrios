import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/validadores.dart';

class Cliente {
  const Cliente({
    required this.id,
    required this.nombre,
    required this.telefono,
    this.correo,
    this.direccion,
    this.rfc,
    this.notas = '',
    this.archivado = false,
    this.creadoPor = '',
    required this.creadoEn,
  });

  final String id;
  final String nombre;

  /// 10 dígitos, sin espacios ni guiones.
  final String telefono;
  final String? correo;
  final String? direccion;
  final String? rfc;
  final String notas;

  /// Borrado lógico: los clientes con presupuestos no se eliminan.
  final bool archivado;
  final String creadoPor;
  final DateTime creadoEn;

  /// "4181234567" -> "418 123 4567"
  String get telefonoFormateado => telefono.length == 10
      ? '${telefono.substring(0, 3)} ${telefono.substring(3, 6)} ${telefono.substring(6)}'
      : telefono;

  String get iniciales {
    final p = nombre.trim().split(RegExp(r'\s+')).where((x) => x.isNotEmpty);
    return p.take(2).map((x) => x[0].toUpperCase()).join();
  }

  bool coincide(String consulta) {
    final q = Validadores.normalizar(consulta);
    if (q.isEmpty) return true;
    final dig = Validadores.soloDigitos(consulta);
    return Validadores.normalizar(nombre).contains(q) ||
        (dig.isNotEmpty && telefono.contains(dig));
  }

  Cliente copyWith({
    String? id,
    String? nombre,
    String? telefono,
    String? correo,
    String? direccion,
    String? rfc,
    String? notas,
    bool? archivado,
  }) =>
      Cliente(
        id: id ?? this.id,
        nombre: nombre ?? this.nombre,
        telefono: telefono ?? this.telefono,
        correo: correo ?? this.correo,
        direccion: direccion ?? this.direccion,
        rfc: rfc ?? this.rfc,
        notas: notas ?? this.notas,
        archivado: archivado ?? this.archivado,
        creadoPor: creadoPor,
        creadoEn: creadoEn,
      );

  factory Cliente.desdeMapa(String id, Map<String, dynamic> m) => Cliente(
        id: id,
        nombre: Leer.texto(m['nombre']),
        telefono: Leer.texto(m['telefono']),
        correo: Leer.textoONulo(m['correo']),
        direccion: Leer.textoONulo(m['direccion']),
        rfc: Leer.textoONulo(m['rfc']),
        notas: Leer.texto(m['notas']),
        archivado: Leer.booleano(m['archivado']),
        creadoPor: Leer.texto(m['creadoPor']),
        creadoEn: Fechas.leerOAhora(m['creadoEn']),
      );

  Map<String, dynamic> aMapa() => {
        'nombre': nombre.trim(),
        'nombreBusqueda': Validadores.normalizar(nombre),
        'telefono': Validadores.soloDigitos(telefono),
        'correo': correo?.trim() ?? '',
        'direccion': direccion?.trim() ?? '',
        'rfc': rfc?.trim().toUpperCase() ?? '',
        'notas': notas.trim(),
        'archivado': archivado,
        'creadoPor': creadoPor,
        'creadoEn': Fechas.aTimestamp(creadoEn),
      };

  /// Copia que se guarda dentro de cada presupuesto.
  Map<String, dynamic> snapshot() => {
        'id': id,
        'nombre': nombre,
        'telefono': telefono,
        'correo': correo ?? '',
        'direccion': direccion ?? '',
        'rfc': rfc ?? '',
      };
}

import '../../../core/notificaciones/recordatorios.dart';
import '../../../core/utilidades/fechas.dart';

enum EstadoVisita {
  programada('programada', 'Programada'),
  realizada('realizada', 'Realizada'),
  cancelada('cancelada', 'Cancelada');

  const EstadoVisita(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static EstadoVisita desde(String? v) =>
      EstadoVisita.values.firstWhere((e) => e.valor == v, orElse: () => programada);
}

/// Visita técnica para tomar medidas (negocios/{n}/visitas/{id}).
class Visita {
  const Visita({
    this.id = '',
    this.clienteId = '',
    required this.clienteNombre,
    this.telefono = '',
    this.direccion = '',
    required this.fecha,
    this.duracionMin = 60,
    this.notas = '',
    this.estado = EstadoVisita.programada,
    this.creadoPor = '',
    this.creadoPorNombre = '',
  });

  final String id;

  /// Cliente guardado (vacío si se capturó a mano).
  final String clienteId;
  final String clienteNombre;
  final String telefono;
  final String direccion;
  final DateTime fecha;
  final int duracionMin;
  final String notas;
  final EstadoVisita estado;
  final String creadoPor;
  final String creadoPorNombre;

  static const duraciones = [30, 60, 90, 120];

  DateTime get fin => fecha.add(Duration(minutes: duracionMin));
  bool get programada => estado == EstadoVisita.programada;

  bool esDelDia(DateTime dia) =>
      fecha.year == dia.year && fecha.month == dia.month && fecha.day == dia.day;

  Visita copiar({EstadoVisita? estado, DateTime? fecha}) => Visita(
        id: id,
        clienteId: clienteId,
        clienteNombre: clienteNombre,
        telefono: telefono,
        direccion: direccion,
        fecha: fecha ?? this.fecha,
        duracionMin: duracionMin,
        notas: notas,
        estado: estado ?? this.estado,
        creadoPor: creadoPor,
        creadoPorNombre: creadoPorNombre,
      );

  factory Visita.desdeMapa(String id, Map<String, dynamic> m) => Visita(
        id: id,
        clienteId: Leer.texto(m['clienteId']),
        clienteNombre: Leer.texto(m['clienteNombre']),
        telefono: Leer.texto(m['telefono']),
        direccion: Leer.texto(m['direccion']),
        fecha: Fechas.leerOAhora(m['fecha']),
        duracionMin: Leer.entero(m['duracionMin'], 60),
        notas: Leer.texto(m['notas']),
        estado: EstadoVisita.desde(Leer.texto(m['estado'])),
        creadoPor: Leer.texto(m['creadoPor']),
        creadoPorNombre: Leer.texto(m['creadoPorNombre']),
      );

  /// Campos del documento; la fecha la convierte el repositorio a Timestamp.
  Map<String, Object?> aMapa(Object fechaFirestore) => {
        'clienteId': clienteId,
        'clienteNombre': clienteNombre.trim(),
        'telefono': telefono.replaceAll(RegExp(r'\D'), ''),
        'direccion': direccion.trim(),
        'fecha': fechaFirestore,
        'duracionMin': duracionMin,
        'notas': notas.trim(),
        'estado': estado.valor,
        'creadoPor': creadoPor,
        'creadoPorNombre': creadoPorNombre,
      };
}

/// Recordatorios de visitas (función pura): una hora antes de cada visita
/// programada, y a las 8:00 del mismo día si la visita es más tarde.
class PlanVisitas {
  PlanVisitas._();

  static const int horaDelDia = 8;

  /// Ids en un rango distinto al de las cotizaciones (≥ 2^30).
  static int idBase(String visitaId) {
    var h = 0x811c9dc5;
    for (final c in visitaId.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    return 0x40000000 | (h & 0x3FFFFFFE);
  }

  static String hora(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static List<Recordatorio> calcular(List<Visita> visitas, DateTime ahora) {
    final lista = <Recordatorio>[];
    for (final v in visitas) {
      if (!v.programada || !v.fecha.isAfter(ahora)) continue;
      final base = idBase(v.id);
      final lugar = v.direccion.isEmpty ? '' : ' en ${v.direccion}';
      final antes = v.fecha.subtract(const Duration(hours: 1));
      if (antes.isAfter(ahora)) {
        lista.add(Recordatorio(
          id: base,
          cuando: antes,
          titulo: 'Visita en 1 hora: ${v.clienteNombre}',
          cuerpo: 'A las ${hora(v.fecha)}$lugar.',
          presupuestoId: 'visita:${v.id}',
        ));
      }
      final manana = DateTime(v.fecha.year, v.fecha.month, v.fecha.day, horaDelDia);
      if (manana.isAfter(ahora) && v.fecha.difference(manana).inMinutes >= 90) {
        lista.add(Recordatorio(
          id: base + 1,
          cuando: manana,
          titulo: 'Hoy tienes visita con ${v.clienteNombre}',
          cuerpo: 'A las ${hora(v.fecha)}$lugar. Lleva flexómetro.',
          presupuestoId: 'visita:${v.id}',
        ));
      }
    }
    return lista;
  }
}

/// Cuadrícula del mes para el calendario (lunes a domingo). Los huecos antes
/// del día 1 y después del último día son null.
class Calendario {
  Calendario._();

  static List<DateTime?> diasDelMes(int anio, int mes) {
    final primero = DateTime(anio, mes, 1);
    final dias = DateTime(anio, mes + 1, 0).day;
    final hueco = primero.weekday - 1; // lunes = 0
    final celdas = <DateTime?>[
      for (var i = 0; i < hueco; i++) null,
      for (var d = 1; d <= dias; d++) DateTime(anio, mes, d),
    ];
    while (celdas.length % 7 != 0) {
      celdas.add(null);
    }
    return celdas;
  }

  static bool mismoDia(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

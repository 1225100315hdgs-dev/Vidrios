import '../../features/presupuestos/domain/presupuesto.dart';
import '../utilidades/dinero.dart';
import '../utilidades/fechas.dart';

/// Un recordatorio programado en el teléfono.
class Recordatorio {
  const Recordatorio({
    required this.id,
    required this.cuando,
    required this.titulo,
    required this.cuerpo,
    required this.presupuestoId,
  });

  /// Id de la notificación (estable para la misma cotización y tipo).
  final int id;
  final DateTime cuando;
  final String titulo;
  final String cuerpo;

  /// Cotización que se abre al tocar la notificación.
  final String presupuestoId;
}

/// Calcula qué recordatorios deben existir (función pura, probada).
///
/// Por cada cotización pendiente o enviada:
///  - Seguimiento: [diasSeguimiento] días después de hacerla, a las 10:00.
///  - Por vencer: un día antes de que venza, a las 10:00.
/// Solo se incluyen los que caen en el futuro.
class PlanRecordatorios {
  const PlanRecordatorios._();

  static const int diasSeguimiento = 2;
  static const int horaAviso = 10;

  static List<Recordatorio> calcular(List<Presupuesto> todos, DateTime ahora) {
    final lista = <Recordatorio>[];
    for (final p in todos) {
      final estado = p.estadoEfectivo(ahora);
      if (estado != EstadoPresupuesto.pendiente && estado != EstadoPresupuesto.enviado) {
        continue;
      }
      final base = idBase(p.id);
      final total = Dinero.formatear(p.totalCentavos);

      final diaSeg = p.fecha.add(const Duration(days: diasSeguimiento));
      final seguimiento = DateTime(diaSeg.year, diaSeg.month, diaSeg.day, horaAviso);
      if (seguimiento.isAfter(ahora)) {
        lista.add(
          Recordatorio(
            id: base,
            cuando: seguimiento,
            titulo: estado == EstadoPresupuesto.enviado ? '¿Ya respondió ${p.clienteNombre}?' : 'Cotización sin enviar',
            cuerpo: estado == EstadoPresupuesto.enviado
                ? '${p.folio} por $total. Dale seguimiento por WhatsApp.'
                : '${p.folio} de ${p.clienteNombre} por $total todavía no se envía.',
            presupuestoId: p.id,
          ),
        );
      }

      final vence = p.vigenteHasta;
      final diaAntes = vence.subtract(const Duration(days: 1));
      final porVencer = DateTime(diaAntes.year, diaAntes.month, diaAntes.day, horaAviso);
      if (porVencer.isAfter(ahora)) {
        lista.add(
          Recordatorio(
            id: base + 1,
            cuando: porVencer,
            titulo: 'Vence mañana: ${p.folio}',
            cuerpo:
                'La cotización de ${p.clienteNombre} por $total vence el '
                '${Fechas.corta(vence)}.',
            presupuestoId: p.id,
          ),
        );
      }
    }
    return lista;
  }

  /// Id par estable a partir del id de Firestore (FNV-1a de 32 bits, sin
  /// signo y dentro del rango de un int de Java). Seguimiento = base,
  /// por vencer = base + 1. Los ids menores a 1000 quedan libres para la
  /// app (prueba, avisos push).
  static int idBase(String presupuestoId) {
    var h = 0x811c9dc5;
    for (final c in presupuestoId.codeUnits) {
      h ^= c;
      h = (h * 0x01000193) & 0xFFFFFFFF;
    }
    final id = (h & 0x3FFFFFFE); // par, < 2^30
    return id < 1000 ? id + 1000 : id;
  }
}

import '../../../core/utilidades/dinero.dart';
import '../../agenda/domain/visita.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/domain/venta.dart';

/// Tipo de aviso: decide el ícono y el color en la pantalla.
enum TipoAviso { visitas, vence, seguimiento, sinEnviar, celebracion, estrella, consejo, enOrden }

/// Un aviso que Vidrín le da al administrador al abrir la app. Se calcula en
/// el teléfono con los datos que ya hay (sin IA ni internet), así no gasta
/// usos diarios y aparece al instante.
class AvisoVidrin {
  const AvisoVidrin({required this.tipo, required this.titulo, required this.detalle, this.ruta, this.accion});

  final TipoAviso tipo;
  final String titulo;
  final String detalle;

  /// A dónde lleva al tocarlo (null: no lleva a ningún lado).
  final String? ruta;

  /// Texto del botón (por ejemplo "Ver agenda").
  final String? accion;

  @override
  String toString() => '$tipo: $titulo';
}

/// Calcula los avisos ordenados por importancia (función pura, probada).
class AvisosVidrin {
  AvisosVidrin._();

  static String _plural(int n, String uno, String varios) => n == 1 ? '1 $uno' : '$n $varios';

  static List<AvisoVidrin> calcular({
    required List<Presupuesto> presupuestos,
    required List<Venta> ventas,
    required List<Visita> visitas,
    required DateTime ahora,
    required String Function(String id) rutaPresupuesto,
    required String rutaAgenda,
    required String rutaPresupuestos,

    /// null si el usuario no es administrador (no puede ver reportes).
    String? rutaReportes,

    /// Pagos que los clientes avisaron y falta confirmar.
    int pagosPorRevisar = 0,
  }) {
    final avisos = <AvisoVidrin>[];
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);

    // 1. Visitas de hoy que faltan.
    final deHoy = visitas.where((v) => v.programada && v.esDelDia(ahora) && v.fin.isAfter(ahora)).toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));
    if (deHoy.isNotEmpty) {
      final p = deHoy.first;
      final hora = '${p.fecha.hour}:${p.fecha.minute.toString().padLeft(2, '0')}';
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.visitas,
          titulo: deHoy.length == 1 ? 'Hoy tienes una visita' : 'Hoy tienes ${deHoy.length} visitas',
          detalle: 'La próxima es a las $hora con ${p.clienteNombre.isEmpty ? 'un cliente' : p.clienteNombre}.',
          ruta: rutaAgenda,
          accion: 'Ver agenda',
        ),
      );
    }

    // 2. Cotizaciones enviadas que vencen en 2 días o menos.
    final limite = hoy.add(const Duration(days: 3));
    final porVencer =
        presupuestos
            .where((p) => p.estadoEfectivo(ahora) == EstadoPresupuesto.enviado && p.vigenteHasta.isBefore(limite))
            .toList()
          ..sort((a, b) => a.vigenteHasta.compareTo(b.vigenteHasta));
    if (porVencer.isNotEmpty) {
      final p = porVencer.first;
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.vence,
          titulo: porVencer.length == 1
              ? 'Una cotización está por vencer'
              : '${porVencer.length} cotizaciones están por vencer',
          detalle:
              'Recuérdale a ${p.clienteNombre} la ${p.folio} '
              '(${Dinero.formatear(p.totalCentavos)}) antes de que venza.',
          ruta: rutaPresupuesto(p.id),
          accion: 'Abrir',
        ),
      );
    }

    // 3. Enviadas sin respuesta desde hace 3 días o más (y que no vencen ya).
    final sinRespuesta = presupuestos
        .where(
          (p) =>
              p.estadoEfectivo(ahora) == EstadoPresupuesto.enviado &&
              !porVencer.contains(p) &&
              ahora.difference(p.actualizadoEn).inDays >= 3,
        )
        .toList();
    if (sinRespuesta.isNotEmpty) {
      final suma = sinRespuesta.fold<int>(0, (s, p) => s + p.totalCentavos);
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.seguimiento,
          titulo: 'Dale seguimiento a ${_plural(sinRespuesta.length, 'cliente', 'clientes')}',
          detalle:
              'Hay ${Dinero.formatear(suma)} en cotizaciones enviadas que '
              'no han respondido en 3 días o más.',
          ruta: rutaPresupuestos,
          accion: 'Ver cotizaciones',
        ),
      );
    }

    // 4. Borradores o pendientes de más de un día sin enviar.
    final sinEnviar = presupuestos.where((p) {
      final e = p.estadoEfectivo(ahora);
      return (e == EstadoPresupuesto.borrador || e == EstadoPresupuesto.pendiente) &&
          ahora.difference(p.fecha).inHours >= 24;
    }).length;
    if (sinEnviar > 0) {
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.sinEnviar,
          titulo: 'Tienes ${_plural(sinEnviar, 'cotización', 'cotizaciones')} sin enviar',
          detalle: 'Mandarla el mismo día sube mucho la probabilidad de que el cliente acepte.',
          ruta: rutaPresupuestos,
          accion: 'Revisar',
        ),
      );
    }

    // 5. Ventas de este mes contra el mismo tramo del mes pasado.
    final inicioMes = DateTime(ahora.year, ahora.month);
    final inicioAnterior = DateTime(ahora.year, ahora.month - 1);
    final corteAnterior = DateTime(ahora.year, ahora.month - 1, ahora.day + 1);
    int suma(DateTime desde, DateTime hasta) => ventas
        .where((v) => v.vigente && !v.fecha.isBefore(desde) && v.fecha.isBefore(hasta))
        .fold<int>(0, (s, v) => s + v.totalCentavos);
    final esteMes = suma(inicioMes, ahora.add(const Duration(seconds: 1)));
    final mesPasado = suma(inicioAnterior, corteAnterior.isAfter(inicioMes) ? inicioMes : corteAnterior);
    if (esteMes > 0 && mesPasado > 0 && esteMes > mesPasado) {
      final pct = ((esteMes - mesPasado) * 100 / mesPasado).round();
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.celebracion,
          titulo: '¡Vas $pct% arriba del mes pasado!',
          detalle:
              'Llevas ${Dinero.formatear(esteMes)} vendidos; a estas alturas del '
              'mes pasado eran ${Dinero.formatear(mesPasado)}.',
          ruta: rutaReportes,
          accion: rutaReportes == null ? null : 'Ver reportes',
        ),
      );
    }

    // 6. Material más cotizado del mes.
    final conteo = <String, int>{};
    for (final p in presupuestos.where((p) => !p.fecha.isBefore(inicioMes))) {
      for (final e in p.elementos) {
        final n = e.materialNombre.trim();
        if (n.isNotEmpty) conteo[n] = (conteo[n] ?? 0) + e.cantidad;
      }
    }
    if (conteo.isNotEmpty) {
      final top = conteo.entries.reduce((a, b) => b.value > a.value ? b : a);
      if (top.value >= 3) {
        avisos.add(
          AvisoVidrin(
            tipo: TipoAviso.estrella,
            titulo: 'Tu vidrio estrella: ${top.key}',
            detalle:
                'Lo has cotizado ${top.value} veces este mes. Revisa que tengas '
                'existencia y que su precio esté al día.',
          ),
        );
      }
    }

    // 7. Conversión baja con suficientes datos.
    final llegaron = presupuestos.where((p) {
      final e = p.estadoEfectivo(ahora);
      return !p.fecha.isBefore(inicioMes) &&
          (e == EstadoPresupuesto.enviado || e == EstadoPresupuesto.aceptado || e == EstadoPresupuesto.rechazado);
    }).toList();
    final aceptadas = llegaron.where((p) => p.estadoEfectivo(ahora) == EstadoPresupuesto.aceptado).length;
    if (llegaron.length >= 5 && aceptadas * 100 / llegaron.length < 30) {
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.consejo,
          titulo: 'Consejo para cerrar más ventas',
          detalle:
              'Este mes se aprobaron $aceptadas de ${llegaron.length}. Prueba ofrecer '
              'dos opciones (vidrio normal y templado): al cliente le es más fácil elegir.',
        ),
      );
    }

    // Con un pago esperando no está «todo en orden».
    if (avisos.isEmpty && pagosPorRevisar > 0) {
      avisos.add(
        AvisoVidrin(
          tipo: TipoAviso.consejo,
          titulo: pagosPorRevisar == 1
              ? 'Te falta confirmar un pago'
              : 'Te faltan $pagosPorRevisar pagos por confirmar',
          detalle: 'Mira en tu banco que haya llegado y confírmalo; tu cliente lo verá en su app.',
        ),
      );
    }

    if (avisos.isEmpty) {
      avisos.add(
        const AvisoVidrin(
          tipo: TipoAviso.enOrden,
          titulo: 'Todo en orden',
          detalle:
              'No hay pendientes urgentes. Buen momento para cotizar o '
              'subir fotos de tus trabajos a la galería.',
        ),
      );
    }
    return avisos;
  }
}

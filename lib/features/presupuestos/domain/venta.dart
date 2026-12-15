import '../../../core/utilidades/fechas.dart';

enum EstadoVenta {
  registrada('registrada', 'Registrada'),
  cancelada('cancelada', 'Cancelada');

  const EstadoVenta(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static EstadoVenta desde(String? v) => EstadoVenta.values
      .firstWhere((e) => e.valor == v, orElse: () => EstadoVenta.registrada);
}

/// Venta: ventas/{presupuestoId}. Lo cotizado y lo vendido se reportan por
/// separado. Pagos parciales y producción llegan en la Etapa 7.
class Venta {
  const Venta({
    required this.id,
    required this.folio,
    required this.clienteNombre,
    required this.totalCentavos,
    required this.pagadoCentavos,
    required this.estado,
    required this.fecha,
  });

  final String id;
  final String folio;
  final String clienteNombre;
  final int totalCentavos;
  final int pagadoCentavos;
  final EstadoVenta estado;
  final DateTime fecha;

  int get saldoCentavos => totalCentavos - pagadoCentavos;
  bool get vigente => estado == EstadoVenta.registrada;

  factory Venta.desdeMapa(String id, Map<String, dynamic> m) => Venta(
        id: id,
        folio: Leer.texto(m['folio']),
        clienteNombre: Leer.texto(m['clienteNombre']),
        totalCentavos: Leer.entero(m['totalCentavos']),
        pagadoCentavos: Leer.entero(m['pagadoCentavos']),
        estado: EstadoVenta.desde(m['estado'] as String?),
        fecha: Fechas.leerOAhora(m['fecha']),
      );
}

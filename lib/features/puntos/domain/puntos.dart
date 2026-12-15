import '../../../core/utilidades/fechas.dart';
import '../../presupuestos/domain/presupuesto.dart';

/// Programa de puntos: el cliente acumula puntos por sus compras y por
/// recomendar a otros clientes, y los canjea por descuento.
///
/// Reglas (las mismas que valida firestore.rules para las compras):
///  - 1 punto por cada $20 de compra (5 % de regreso).
///  - 100 puntos por cada recomendación que se convierte en trabajo.
///  - 1 punto = $1 de descuento; se canjean desde 100 puntos.
class ProgramaPuntos {
  ProgramaPuntos._();

  static const int centavosPorPunto = 2000;
  static const int puntosRecomendacion = 100;
  static const int valorPuntoCentavos = 100;
  static const int minimoCanje = 100;

  static int puntosPorCompra(int totalCentavos) =>
      totalCentavos <= 0 ? 0 : totalCentavos ~/ centavosPorPunto;

  static int valorCentavos(int puntos) => puntos * valorPuntoCentavos;

  static int saldo(Iterable<MovimientoPuntos> movimientos) =>
      movimientos.fold(0, (s, m) => s + m.puntos);

  static String idCompra(String presupuestoId) => 'compra_$presupuestoId';

  /// Cotizaciones aprobadas del cliente que todavía no se acreditan.
  static List<Presupuesto> comprasPendientes(
    String clienteId,
    Iterable<Presupuesto> presupuestos,
    Iterable<MovimientoPuntos> movimientos,
  ) {
    final acreditadas = {
      for (final m in movimientos)
        if (m.tipo == TipoMovimiento.compra && m.presupuestoId.isNotEmpty) m.presupuestoId,
    };
    return [
      for (final p in presupuestos)
        if (p.clienteId == clienteId &&
            p.estado == EstadoPresupuesto.aceptado &&
            !acreditadas.contains(p.id) &&
            puntosPorCompra(p.totalCentavos) > 0)
          p,
    ];
  }

  /// Saldo por cliente, de mayor a menor (solo saldos positivos).
  static List<(String clienteId, String nombre, int saldo)> ranking(
      Iterable<MovimientoPuntos> movimientos) {
    final saldos = <String, int>{};
    final nombres = <String, String>{};
    for (final m in movimientos) {
      saldos[m.clienteId] = (saldos[m.clienteId] ?? 0) + m.puntos;
      if (m.clienteNombre.isNotEmpty) nombres[m.clienteId] = m.clienteNombre;
    }
    final lista = [
      for (final e in saldos.entries)
        if (e.value > 0) (e.key, nombres[e.key] ?? 'Cliente', e.value),
    ]..sort((a, b) => b.$3.compareTo(a.$3));
    return lista;
  }

  /// Error al canjear, o null si se puede.
  static String? validarCanje(int puntos, int saldo) {
    if (puntos < minimoCanje) return 'Se canjean desde $minimoCanje puntos.';
    if (puntos > saldo) return 'El cliente solo tiene $saldo puntos.';
    return null;
  }
}

enum TipoMovimiento {
  compra('compra', 'Compra'),
  recomendacion('recomendacion', 'Recomendación'),
  canje('canje', 'Canje'),
  ajuste('ajuste', 'Ajuste');

  const TipoMovimiento(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static TipoMovimiento desde(String? v) =>
      TipoMovimiento.values.firstWhere((e) => e.valor == v, orElse: () => ajuste);
}

/// Movimiento de puntos (negocios/{n}/puntos/{id}). Los canjes son negativos.
class MovimientoPuntos {
  const MovimientoPuntos({
    required this.id,
    required this.clienteId,
    this.clienteNombre = '',
    required this.tipo,
    required this.puntos,
    this.descripcion = '',
    this.presupuestoId = '',
    required this.fecha,
    this.creadoPorNombre = '',
  });

  final String id;
  final String clienteId;
  final String clienteNombre;
  final TipoMovimiento tipo;
  final int puntos;
  final String descripcion;
  final String presupuestoId;
  final DateTime fecha;
  final String creadoPorNombre;

  factory MovimientoPuntos.desdeMapa(String id, Map<String, dynamic> m) => MovimientoPuntos(
        id: id,
        clienteId: Leer.texto(m['clienteId']),
        clienteNombre: Leer.texto(m['clienteNombre']),
        tipo: TipoMovimiento.desde(Leer.texto(m['tipo'])),
        puntos: Leer.entero(m['puntos']),
        descripcion: Leer.texto(m['descripcion']),
        presupuestoId: Leer.texto(m['presupuestoId']),
        fecha: Fechas.leerOAhora(m['fecha']),
        creadoPorNombre: Leer.texto(m['creadoPorNombre']),
      );
}

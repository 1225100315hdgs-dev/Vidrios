import '../../../core/utilidades/fechas.dart';

/// Cómo pagó el cliente (no hay pasarela: la liga y la transferencia las
/// confirma el administrador a mano).
enum MetodoPago {
  liga('liga', 'Tarjeta (liga de pago)'),
  transferencia('transferencia', 'Transferencia'),
  efectivo('efectivo', 'Efectivo en la vidriería');

  const MetodoPago(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static MetodoPago desde(String? v) =>
      MetodoPago.values.firstWhere((m) => m.valor == v, orElse: () => transferencia);
}

/// Cómo recibe el cliente su trabajo.
enum Entrega {
  recoger('recoger', 'Paso a recoger', 'Listo para recoger'),
  instalacion('instalacion', 'Instalación a domicilio', 'En instalación');

  const Entrega(this.valor, this.etiqueta, this.etapaFinal);
  final String valor;
  final String etiqueta;

  /// Cómo se llama la etapa previa a "Terminado" en la línea de tiempo.
  final String etapaFinal;

  static Entrega desde(String? v) =>
      Entrega.values.firstWhere((e) => e.valor == v, orElse: () => instalacion);
}

enum EstadoPago {
  avisado('avisado', 'Por revisar'),
  confirmado('confirmado', 'Confirmado'),
  rechazado('rechazado', 'No se encontró');

  const EstadoPago(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static EstadoPago desde(String? v) =>
      EstadoPago.values.firstWhere((e) => e.valor == v, orElse: () => avisado);
}

/// negocios/{n}/pagos/{presupuestoId}: el cliente avisa "Ya pagué" y el
/// administrador lo confirma (o dice que no llegó).
class AvisoPago {
  const AvisoPago({
    required this.presupuestoId,
    required this.clienteId,
    required this.folio,
    required this.montoCentavos,
    required this.totalCentavos,
    required this.metodo,
    required this.entrega,
    required this.estado,
    this.referencia = '',
    this.nota = '',
    this.avisadoEn,
    this.revisadoEn,
  });

  final String presupuestoId;
  final String clienteId;
  final String folio;
  final int montoCentavos;
  final int totalCentavos;
  final MetodoPago metodo;
  final Entrega entrega;
  final EstadoPago estado;
  final String referencia;

  /// Lo que escribe el administrador si el pago no llegó.
  final String nota;
  final DateTime? avisadoEn;
  final DateTime? revisadoEn;

  /// Lo que falta pagar (al recoger o al instalar).
  int get restaCentavos =>
      (totalCentavos - montoCentavos).clamp(0, totalCentavos);

  bool get pagadoCompleto => estado == EstadoPago.confirmado && restaCentavos == 0;

  factory AvisoPago.desdeMapa(String id, Map<String, dynamic> m) => AvisoPago(
        presupuestoId: id,
        clienteId: Leer.texto(m['clienteId']),
        folio: Leer.texto(m['folio']),
        montoCentavos: (m['montoCentavos'] as num?)?.toInt() ?? 0,
        totalCentavos: (m['totalCentavos'] as num?)?.toInt() ?? 0,
        metodo: MetodoPago.desde(m['metodo'] as String?),
        entrega: Entrega.desde(m['entrega'] as String?),
        estado: EstadoPago.desde(m['estado'] as String?),
        referencia: Leer.texto(m['referencia']),
        nota: Leer.texto(m['nota']),
        avisadoEn: Fechas.leer(m['avisadoEn']),
        revisadoEn: Fechas.leer(m['revisadoEn']),
      );

  /// Opciones de monto: el anticipo (si es menor que el total) y el total.
  static List<int> opcionesMonto(int totalCentavos, int anticipoCentavos) => [
        if (anticipoCentavos > 0 && anticipoCentavos < totalCentavos) anticipoCentavos,
        totalCentavos,
      ];
}

import '../../../core/utilidades/dinero.dart';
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

  static MetodoPago desde(String? v) => MetodoPago.values.firstWhere((m) => m.valor == v, orElse: () => transferencia);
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

  static Entrega desde(String? v) => Entrega.values.firstWhere((e) => e.valor == v, orElse: () => instalacion);
}

enum EstadoPago {
  avisado('avisado', 'Por revisar'),
  confirmado('confirmado', 'Confirmado'),
  rechazado('rechazado', 'No se encontró');

  const EstadoPago(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static EstadoPago desde(String? v) => EstadoPago.values.firstWhere((e) => e.valor == v, orElse: () => avisado);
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
    this.anteriorCentavos = 0,
    this.anteriorEn,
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

  /// El anticipo que ya estaba pagado cuando se registró el resto, y cuándo
  /// ([montoCentavos] es siempre todo lo pagado hasta hoy).
  final int anteriorCentavos;
  final DateTime? anteriorEn;

  /// Lo que falta pagar (al recoger o al instalar).
  int get restaCentavos => (totalCentavos - montoCentavos).clamp(0, totalCentavos);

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
    anteriorCentavos: Leer.entero(m['anteriorCentavos']),
    anteriorEn: Fechas.leer(m['anteriorEn']),
  );

  /// Opciones de monto: el anticipo (si es menor que el total) y el total.
  static List<int> opcionesMonto(int totalCentavos, int anticipoCentavos) => [
    if (anticipoCentavos > 0 && anticipoCentavos < totalCentavos) anticipoCentavos,
    totalCentavos,
  ];
}

/// Números del tablero de Cobros: lo cobrado en el mes, lo que falta revisar
/// y lo que los clientes todavía deben (el resto del anticipo).
class ResumenCobros {
  const ResumenCobros({
    required this.cobradoMesCentavos,
    required this.pagosMes,
    required this.porRevisar,
    required this.porRevisarCentavos,
    required this.porCobrarCentavos,
  });

  final int cobradoMesCentavos;
  final int pagosMes;
  final int porRevisar;
  final int porRevisarCentavos;
  final int porCobrarCentavos;

  /// [canceladas]: cotizaciones que ya no se van a cobrar.
  static ResumenCobros calcular(Iterable<AvisoPago> pagos, DateTime ahora, {Set<String> canceladas = const {}}) {
    var cobrado = 0, n = 0, revisar = 0, revisarMonto = 0, porCobrar = 0;
    void suma(int centavos, DateTime? f) {
      if (centavos <= 0 || f == null || f.year != ahora.year || f.month != ahora.month) return;
      cobrado += centavos;
      n++;
    }

    for (final a in pagos) {
      switch (a.estado) {
        case EstadoPago.confirmado:
          // El anticipo y el resto cuentan cada uno en su mes.
          suma(a.montoCentavos - a.anteriorCentavos, a.revisadoEn ?? a.avisadoEn);
          suma(a.anteriorCentavos, a.anteriorEn);
          if (!canceladas.contains(a.presupuestoId)) porCobrar += a.restaCentavos;
        case EstadoPago.avisado:
          revisar++;
          revisarMonto += a.montoCentavos;
        case EstadoPago.rechazado:
          break;
      }
    }
    return ResumenCobros(
      cobradoMesCentavos: cobrado,
      pagosMes: n,
      porRevisar: revisar,
      porRevisarCentavos: revisarMonto,
      porCobrarCentavos: porCobrar,
    );
  }
}

/// Cómo va el pago de una cotización, para la etiqueta de las listas.
enum SituacionPago {
  porRevisar('Pago por revisar'),
  anticipo('Anticipo pagado'),
  pagado('Pagado'),
  rechazado('Pago no encontrado');

  const SituacionPago(this.etiqueta);
  final String etiqueta;

  static SituacionPago? de(AvisoPago? a) {
    if (a == null) return null;
    return switch (a.estado) {
      EstadoPago.avisado => porRevisar,
      EstadoPago.rechazado => rechazado,
      EstadoPago.confirmado => a.restaCentavos == 0 ? pagado : anticipo,
    };
  }
}

/// Un pago que cambió desde la última vez que se vio (para avisar al
/// momento: al administrador cuando el cliente paga y al cliente cuando se
/// confirma). [antes] es null si el pago es nuevo.
class CambioPago {
  const CambioPago(this.aviso, this.antes);
  final AvisoPago aviso;
  final EstadoPago? antes;
}

class CambiosPago {
  CambiosPago._();

  /// Huella de un pago: cambia si cambia el estado o el monto.
  static String huella(AvisoPago a) => '${a.estado.valor}|${a.montoCentavos}';

  /// Compara con lo ya visto (id → huella). Devuelve los pagos nuevos o con
  /// otro estado/monto, y el mapa actualizado para guardarlo.
  static (List<CambioPago>, Map<String, String>) detectar(Map<String, String> vistos, Iterable<AvisoPago> actuales) {
    final cambios = <CambioPago>[];
    final nuevo = <String, String>{};
    for (final a in actuales) {
      final h = huella(a);
      nuevo[a.presupuestoId] = h;
      final previo = vistos[a.presupuestoId];
      if (previo == h) continue;
      final antes = previo == null ? null : EstadoPago.desde(previo.split('|').first);
      cambios.add(CambioPago(a, antes));
    }
    return (cambios, nuevo);
  }

  /// Título y texto del aviso para quien tiene la sesión, o null si ese cambio
  /// no le interesa (p. ej. el cliente no se avisa a sí mismo).
  static (String, String)? mensaje(AvisoPago a, {required bool esAdmin, String clienteNombre = 'Un cliente'}) {
    final monto = Dinero.formatear(a.montoCentavos);
    if (esAdmin) {
      return a.estado == EstadoPago.avisado
          ? ('Pago por revisar', '$clienteNombre avisó que pagó $monto de ${a.folio}')
          : null;
    }
    return switch (a.estado) {
      EstadoPago.avisado => null,
      EstadoPago.confirmado => (
        'Pago confirmado',
        a.restaCentavos == 0
            ? 'Recibimos $monto de ${a.folio}. Tu trabajo está pagado.'
            : 'Recibimos $monto de ${a.folio}. Resta ${Dinero.formatear(a.restaCentavos)}.',
      ),
      EstadoPago.rechazado => ('Revisa tu pago', 'La vidriería no encontró tu pago de ${a.folio}: ${a.nota}'),
    };
  }
}

import '../../../core/utilidades/fechas.dart';
import '../../presupuestos/domain/presupuesto.dart';

/// Etapas del trabajo, estilo "seguimiento de pedido":
/// Cotizado → Aprobado → En corte → En instalación → Terminado.
/// "Cotizado" y "Aprobado" salen del estado de la cotización; las demás se
/// guardan en negocios/{n}/seguimiento/{presupuestoId}.
enum EtapaTrabajo {
  cotizado('cotizado', 'Cotizado', 'Se hizo la cotización.'),
  aprobado('aprobado', 'Aprobado', 'El cliente aceptó la cotización.'),
  corte('corte', 'En corte', 'El vidrio y el aluminio se cortan en el taller.'),
  instalacion('instalacion', 'En instalación', 'Se instala en el domicilio del cliente.'),
  terminado('terminado', 'Terminado', 'Trabajo entregado.');

  const EtapaTrabajo(this.valor, this.etiqueta, this.descripcion);
  final String valor;
  final String etiqueta;
  final String descripcion;

  /// Etapas que se pueden guardar (las que valida firestore.rules).
  static const guardables = [aprobado, corte, instalacion, terminado];

  static EtapaTrabajo desde(String? v) => EtapaTrabajo.values.firstWhere((e) => e.valor == v, orElse: () => aprobado);

  EtapaTrabajo? get siguiente => index + 1 < EtapaTrabajo.values.length ? EtapaTrabajo.values[index + 1] : null;

  /// Avance de 0 a 1 para la línea de tiempo.
  double get avance => index / (EtapaTrabajo.values.length - 1);

  /// Nombre de la etapa según cómo lo recibe el cliente: si pasa por él, no
  /// hay instalación.
  String nombre({bool recoger = false}) => recoger && this == instalacion ? 'Listo para recoger' : etiqueta;

  /// Qué pasa en esta etapa, para la vidriería.
  String explica({bool recoger = false}) =>
      recoger && this == instalacion ? 'El cliente pasa por él a la vidriería.' : descripcion;

  /// Mensaje de WhatsApp para avisar al cliente que su trabajo avanzó.
  /// [recoger]: el cliente pasa por él en vez de que se lo instalen.
  String mensajeCliente({required String cliente, required String folio, String negocio = '', bool recoger = false}) {
    final nombre = cliente.trim().split(RegExp(r'\s+')).first;
    final hola = nombre.isEmpty ? 'Hola' : 'Hola $nombre';
    final firma = negocio.trim().isEmpty ? '' : '\n— ${negocio.trim()}';
    return switch (this) {
      cotizado => '$hola, tu cotización $folio está lista. Cualquier duda, aquí estoy.$firma',
      aprobado =>
        '$hola, ¡gracias por aprobar la cotización $folio! Ya la registramos y te avisamos cada avance.$firma',
      corte =>
        '$hola, tu trabajo ($folio) ya está en corte en el taller. '
            'Te aviso cuando esté listo para ${recoger ? 'que pases por él' : 'instalar'}.$firma',
      instalacion when recoger => '$hola, tu trabajo ($folio) ya está listo. Puedes pasar por él a la vidriería.$firma',
      instalacion => '$hola, tu trabajo ($folio) está listo para instalación. ¿Qué día y hora te quedan bien?$firma',
      terminado =>
        '$hola, tu trabajo ($folio) quedó terminado. ¡Gracias por tu confianza! Si te gustó, nos ayudas mucho recomendándonos.$firma',
    };
  }
}

/// Un cambio de etapa.
class PasoSeguimiento {
  const PasoSeguimiento({required this.etapa, required this.fecha, this.porNombre = ''});

  final EtapaTrabajo etapa;
  final DateTime fecha;
  final String porNombre;

  factory PasoSeguimiento.desdeMapa(Map<String, dynamic> m) => PasoSeguimiento(
    etapa: EtapaTrabajo.desde(Leer.texto(m['etapa'])),
    fecha: Fechas.leerOAhora(m['fecha']),
    porNombre: Leer.texto(m['porNombre']),
  );
}

/// Seguimiento guardado de un trabajo aprobado.
class Seguimiento {
  const Seguimiento({
    required this.presupuestoId,
    required this.etapa,
    this.folio = '',
    this.clienteNombre = '',
    this.historial = const [],
    this.actualizadoEn,
  });

  final String presupuestoId;
  final EtapaTrabajo etapa;
  final String folio;
  final String clienteNombre;
  final List<PasoSeguimiento> historial;
  final DateTime? actualizadoEn;

  factory Seguimiento.desdeMapa(String id, Map<String, dynamic> m) => Seguimiento(
    presupuestoId: id,
    etapa: EtapaTrabajo.desde(Leer.texto(m['etapa'])),
    folio: Leer.texto(m['folio']),
    clienteNombre: Leer.texto(m['clienteNombre']),
    historial: [for (final h in Leer.listaMapas(m['historial'])) PasoSeguimiento.desdeMapa(h)],
    actualizadoEn: Fechas.leer(m['actualizadoEn']),
  );

  /// Fecha en que se llegó a [e] (la última vez), si se registró.
  DateTime? fechaDe(EtapaTrabajo e) {
    for (final h in historial.reversed) {
      if (h.etapa == e) return h.fecha;
    }
    return null;
  }
}

/// Reglas de la línea de tiempo (funciones puras).
class LineaTrabajo {
  LineaTrabajo._();

  /// Etapa actual a partir de la cotización y su seguimiento guardado.
  static EtapaTrabajo etapaDe(Presupuesto p, Seguimiento? s) {
    if (p.estado != EstadoPresupuesto.aceptado) return EtapaTrabajo.cotizado;
    return s?.etapa ?? EtapaTrabajo.aprobado;
  }

  /// El seguimiento solo se mueve en cotizaciones aprobadas.
  static bool puedeAvanzar(Presupuesto p) => p.estado == EstadoPresupuesto.aceptado;

  /// Fecha que se muestra junto a cada etapa.
  static DateTime? fechaDe(EtapaTrabajo e, Presupuesto p, Seguimiento? s) {
    if (e == EtapaTrabajo.cotizado) return p.fecha;
    final guardada = s?.fechaDe(e);
    if (guardada != null) return guardada;
    if (e == EtapaTrabajo.aprobado && p.estado == EstadoPresupuesto.aceptado) {
      for (final h in p.historial.reversed) {
        if (h.estado == EstadoPresupuesto.aceptado) return h.fecha;
      }
    }
    return null;
  }

  /// Historial nuevo al pasar a [nueva] (máximo 50 pasos, como en las reglas).
  static List<Map<String, Object?>> historialCon(
    Seguimiento? actual,
    EtapaTrabajo nueva, {
    required DateTime cuando,
    required String porNombre,
    required Object Function(DateTime) aFecha,
  }) {
    final pasos = [
      for (final h in actual?.historial ?? const <PasoSeguimiento>[])
        {'etapa': h.etapa.valor, 'fecha': aFecha(h.fecha), 'porNombre': h.porNombre},
      {'etapa': nueva.valor, 'fecha': aFecha(cuando), 'porNombre': porNombre},
    ];
    return pasos.length > 50 ? pasos.sublist(pasos.length - 50) : pasos;
  }
}

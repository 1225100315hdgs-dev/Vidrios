import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/utilidades/fechas.dart';

enum TipoTrabajo {
  ventanas('ventanas', 'Ventanas'),
  puertas('puertas_vidrio', 'Puertas de vidrio'),
  canceles('canceles_bano', 'Canceles de baño'),
  espejos('espejos', 'Espejos'),
  domos('domos', 'Domos'),
  barandales('barandales', 'Barandales'),
  vitrinas('vitrinas', 'Vitrinas'),
  divisiones('divisiones_oficina', 'Divisiones de oficina'),
  otros('otros', 'Otros');

  const TipoTrabajo(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static TipoTrabajo desde(String? v) => TipoTrabajo.values
      .firstWhere((t) => t.valor == v, orElse: () => TipoTrabajo.otros);
}

enum EstadoPresupuesto {
  borrador('borrador', 'Borrador'),
  pendiente('pendiente', 'Pendiente'),
  enviado('enviado', 'Enviada'),
  aceptado('aceptado', 'Aprobada'),
  rechazado('rechazado', 'Rechazada'),
  cancelado('cancelado', 'Cancelada'),

  /// No se guarda: se calcula cuando un pendiente o enviado pasa su vigencia.
  vencido('vencido', 'Vencida');

  const EstadoPresupuesto(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static EstadoPresupuesto desde(String? v) => EstadoPresupuesto.values
      .firstWhere((e) => e.valor == v, orElse: () => EstadoPresupuesto.borrador);

  /// Transiciones permitidas (las mismas que valida firestore.rules).
  List<EstadoPresupuesto> get siguientes => switch (this) {
        borrador => const [pendiente, cancelado],
        pendiente => const [enviado, aceptado, rechazado, cancelado, borrador],
        // Regresar a borrador permite corregirla y volver a mandarla.
        enviado => const [aceptado, rechazado, cancelado, borrador],
        aceptado => const [cancelado],
        rechazado || cancelado || vencido => const [],
      };

  bool puedeCambiarA(EstadoPresupuesto e) => siguientes.contains(e);

  /// Se puede corregir: en borrador directo; pendiente o enviada regresando
  /// primero a borrador.
  bool get editable => this == borrador || this == pendiente || this == enviado;
}

enum MotivoRechazo {
  precio('precio', 'Precio'),
  tiempo('tiempo', 'Tiempo de entrega'),
  competencia('competencia', 'Se fue con otro'),
  otro('otro', 'Otro');

  const MotivoRechazo(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static MotivoRechazo? desde(String? v) {
    for (final m in MotivoRechazo.values) {
      if (m.valor == v) return m;
    }
    return null;
  }
}

class AccesorioElemento {
  const AccesorioElemento({
    this.accesorioId,
    required this.nombre,
    required this.precioCentavos,
    required this.cantidad,
  });

  final String? accesorioId;
  final String nombre;

  /// Copia del precio del catálogo al momento de cotizar.
  final int precioCentavos;
  final int cantidad;

  AccesorioCalculo get calculo => AccesorioCalculo(
      nombre: nombre, precioCentavos: precioCentavos, cantidad: cantidad);

  factory AccesorioElemento.desdeMapa(Map<String, dynamic> m) =>
      AccesorioElemento(
        accesorioId: Leer.textoONulo(m['accesorioId']),
        nombre: Leer.texto(m['nombre']),
        precioCentavos: Leer.entero(m['precioCentavos']),
        cantidad: Leer.entero(m['cantidad'], 1),
      );

  Map<String, dynamic> aMapa() => {
        'accesorioId': accesorioId,
        'nombre': nombre,
        'precioCentavos': precioCentavos,
        'cantidad': cantidad,
      };
}

/// Elemento del presupuesto: SOLO datos de entrada con precios copiados.
class ElementoPresupuesto {
  const ElementoPresupuesto({
    required this.id,
    required this.nombre,
    this.materialId,
    this.materialNombre = '',
    this.tipoVidrio = '',
    this.grosorMm = 0,
    required this.altoCm,
    required this.anchoCm,
    required this.cantidad,
    required this.precioM2Centavos,
    this.accesorios = const [],
    this.modoManoObra = ModoManoObra.fijo,
    this.tarifaManoObraCentavos = 0,
    this.pulirCantos = false,
    this.precioPulidoMlCentavos = 0,
    this.perforaciones = 0,
    this.precioPerforacionCentavos = 0,
    this.observaciones = '',
    this.fotos = const [],
    this.precioEspecial = false,
  });

  final String id;
  final String nombre;
  final String? materialId;
  final String materialNombre;
  final String tipoVidrio;
  final double grosorMm;
  final double altoCm;
  final double anchoCm;
  final int cantidad;
  final int precioM2Centavos;
  final List<AccesorioElemento> accesorios;
  final ModoManoObra modoManoObra;
  final int tarifaManoObraCentavos;
  final bool pulirCantos;
  final int precioPulidoMlCentavos;
  final int perforaciones;
  final int precioPerforacionCentavos;
  final String observaciones;

  /// Fotos de la medida (ids en negocios/{n}/fotosMedidas).
  final List<String> fotos;

  /// El precio por m² se escribió a mano (distinto al del catálogo). Así
  /// "Usar los precios de hoy" no lo reemplaza.
  final bool precioEspecial;

  ElementoCalculo get calculo => ElementoCalculo(
        altoCm: altoCm,
        anchoCm: anchoCm,
        cantidad: cantidad,
        precioM2Centavos: precioM2Centavos,
        accesorios: [for (final a in accesorios) a.calculo],
        modoManoObra: modoManoObra,
        tarifaManoObraCentavos: tarifaManoObraCentavos,
        pulirCantos: pulirCantos,
        precioPulidoMlCentavos: precioPulidoMlCentavos,
        perforaciones: perforaciones,
        precioPerforacionCentavos: precioPerforacionCentavos,
      );

  String get descripcionMaterial {
    final g = grosorMm <= 0
        ? ''
        : ' ${grosorMm == grosorMm.roundToDouble() ? grosorMm.toInt() : grosorMm} mm';
    final base = materialNombre.isNotEmpty ? materialNombre : tipoVidrio;
    return '$base$g'.trim();
  }

  /// Copia con otro precio por m². [especial] = true si se escribió a mano.
  ElementoPresupuesto conPrecioM2(int centavos, {bool especial = false}) =>
      copyWith(precioM2Centavos: centavos, precioEspecial: especial);

  ElementoPresupuesto copyWith({
    String? id,
    String? nombre,
    int? precioM2Centavos,
    bool? precioEspecial,
    double? anchoCm,
    double? altoCm,
    int? cantidad,
  }) =>
      ElementoPresupuesto(
        id: id ?? this.id,
        nombre: nombre ?? this.nombre,
        materialId: materialId,
        materialNombre: materialNombre,
        tipoVidrio: tipoVidrio,
        grosorMm: grosorMm,
        altoCm: altoCm ?? this.altoCm,
        anchoCm: anchoCm ?? this.anchoCm,
        cantidad: cantidad ?? this.cantidad,
        precioM2Centavos: precioM2Centavos ?? this.precioM2Centavos,
        accesorios: accesorios,
        modoManoObra: modoManoObra,
        tarifaManoObraCentavos: tarifaManoObraCentavos,
        pulirCantos: pulirCantos,
        precioPulidoMlCentavos: precioPulidoMlCentavos,
        perforaciones: perforaciones,
        precioPerforacionCentavos: precioPerforacionCentavos,
        observaciones: observaciones,
        fotos: fotos,
        precioEspecial: precioEspecial ?? this.precioEspecial,
      );

  factory ElementoPresupuesto.desdeMapa(Map<String, dynamic> m) =>
      ElementoPresupuesto(
        id: Leer.texto(m['id']),
        nombre: Leer.texto(m['nombre']),
        materialId: Leer.textoONulo(m['materialId']),
        materialNombre: Leer.texto(m['materialNombre']),
        tipoVidrio: Leer.texto(m['tipoVidrio']),
        grosorMm: Leer.decimal(m['grosorMm']),
        altoCm: Leer.decimal(m['altoCm']),
        anchoCm: Leer.decimal(m['anchoCm']),
        cantidad: Leer.entero(m['cantidad'], 1),
        precioM2Centavos: Leer.entero(m['precioM2Centavos']),
        accesorios: Leer.listaMapas(m['accesorios'])
            .map(AccesorioElemento.desdeMapa)
            .toList(),
        modoManoObra: ModoManoObra.desde(m['modoManoObra'] as String?),
        tarifaManoObraCentavos: Leer.entero(m['tarifaManoObraCentavos']),
        pulirCantos: Leer.booleano(m['pulirCantos']),
        precioPulidoMlCentavos: Leer.entero(m['precioPulidoMlCentavos']),
        perforaciones: Leer.entero(m['perforaciones']),
        precioPerforacionCentavos: Leer.entero(m['precioPerforacionCentavos']),
        observaciones: Leer.texto(m['observaciones']),
        fotos: [
          for (final f in (m['fotos'] as List?) ?? const [])
            if (f is String) f,
        ],
        precioEspecial: Leer.booleano(m['precioEspecial']),
      );

  Map<String, dynamic> aMapa() => {
        'id': id,
        'nombre': nombre.trim(),
        'materialId': materialId,
        'materialNombre': materialNombre,
        'tipoVidrio': tipoVidrio,
        'grosorMm': grosorMm,
        'altoCm': altoCm,
        'anchoCm': anchoCm,
        'cantidad': cantidad,
        'precioM2Centavos': precioM2Centavos,
        'accesorios': [for (final a in accesorios) a.aMapa()],
        'modoManoObra': modoManoObra.valor,
        'tarifaManoObraCentavos': tarifaManoObraCentavos,
        'pulirCantos': pulirCantos,
        'precioPulidoMlCentavos': precioPulidoMlCentavos,
        'perforaciones': perforaciones,
        'precioPerforacionCentavos': precioPerforacionCentavos,
        'observaciones': observaciones.trim(),
        'fotos': fotos,
        'precioEspecial': precioEspecial,
      };
}

class CostoAdicional {
  const CostoAdicional({required this.concepto, required this.montoCentavos});
  final String concepto;
  final int montoCentavos;

  factory CostoAdicional.desdeMapa(Map<String, dynamic> m) => CostoAdicional(
        concepto: Leer.texto(m['concepto']),
        montoCentavos: Leer.entero(m['montoCentavos']),
      );
  Map<String, dynamic> aMapa() =>
      {'concepto': concepto, 'montoCentavos': montoCentavos};
}

class CambioEstado {
  const CambioEstado({
    required this.estado,
    required this.fecha,
    required this.usuarioNombre,
    this.motivo,
  });

  final EstadoPresupuesto estado;
  final DateTime fecha;
  final String usuarioNombre;
  final String? motivo;

  factory CambioEstado.desdeMapa(Map<String, dynamic> m) => CambioEstado(
        estado: EstadoPresupuesto.desde(m['estado'] as String?),
        fecha: Fechas.leerOAhora(m['fecha']),
        usuarioNombre: Leer.texto(m['usuarioNombre']),
        motivo: Leer.textoONulo(m['motivo']),
      );

  Map<String, dynamic> aMapa() => {
        'estado': estado.valor,
        'fecha': Fechas.aTimestamp(fecha),
        'usuarioNombre': usuarioNombre,
        if (motivo != null) 'motivo': motivo,
      };
}

/// Presupuesto con copia (snapshot) de cliente, negocio, precios y
/// parámetros: un cambio posterior en el catálogo o la configuración no lo
/// altera.
class Presupuesto {
  const Presupuesto({
    required this.id,
    required this.folio,
    this.folioTemporal = false,
    required this.fecha,
    required this.estado,
    required this.cliente,
    required this.negocio,
    required this.tipoTrabajo,
    this.descripcion = '',
    required this.elementos,
    this.adicionales = const [],
    this.tipoDescuento = TipoDescuento.porcentaje,
    this.descuentoPct = 0,
    this.descuentoMontoCentavos = 0,
    required this.parametros,
    this.tiempoEntrega = '',
    this.vigenciaDias = 15,
    this.observaciones = '',
    this.condiciones = '',
    this.historial = const [],
    this.motivoRechazo,
    required this.creadoPor,
    this.creadoPorNombre = '',
    required this.actualizadoEn,
    this.totalGuardadoCentavos = 0,
    this.fotosHoja = const [],
  });

  final String id;
  final String folio;

  /// Folio asignado sin conexión ("TMP-…"); se reemplaza al sincronizar.
  final bool folioTemporal;
  final DateTime fecha;
  final EstadoPresupuesto estado;
  final Map<String, dynamic> cliente;
  final Map<String, dynamic> negocio;
  final TipoTrabajo tipoTrabajo;
  final String descripcion;
  final List<ElementoPresupuesto> elementos;
  final List<CostoAdicional> adicionales;
  final TipoDescuento tipoDescuento;
  final double descuentoPct;
  final int descuentoMontoCentavos;
  final ParametrosCalculo parametros;
  final String tiempoEntrega;
  final int vigenciaDias;
  final String observaciones;
  final String condiciones;
  final List<CambioEstado> historial;
  final MotivoRechazo? motivoRechazo;
  final String creadoPor;
  final String creadoPorNombre;
  final DateTime actualizadoEn;
  final int totalGuardadoCentavos;

  /// Fotos de la hoja con las medidas que trajo el cliente (ids en
  /// negocios/{n}/fotosMedidas). Al enviarse la cotización ya no cambian:
  /// sirven de evidencia si hay una reclamación.
  final List<String> fotosHoja;

  String get clienteId => Leer.texto(cliente['id']);
  String get clienteNombre => Leer.texto(cliente['nombre']);
  String get clienteTelefono => Leer.texto(cliente['telefono']);

  DateTime get vigenteHasta => Fechas.finDelDiaMas(fecha, vigenciaDias);

  /// Estado que se muestra: pendiente o enviado con la vigencia vencida se
  /// ve como "Vencido" sin necesidad de un proceso en el servidor.
  EstadoPresupuesto estadoEfectivo([DateTime? ahora]) {
    final hoy = ahora ?? DateTime.now();
    if ((estado == EstadoPresupuesto.pendiente ||
            estado == EstadoPresupuesto.enviado) &&
        hoy.isAfter(vigenteHasta)) {
      return EstadoPresupuesto.vencido;
    }
    return estado;
  }

  ResultadoPresupuesto get resultado => const CalculadoraPresupuesto().calcular(
        elementos: [for (final e in elementos) e.calculo],
        parametros: parametros,
        adicionalesCentavos: [for (final a in adicionales) a.montoCentavos],
        tipoDescuento: tipoDescuento,
        descuentoPct: descuentoPct,
        descuentoMontoCentavos: descuentoMontoCentavos,
      );

  int get totalCentavos {
    try {
      return resultado.total;
    } on ErrorCalculo {
      return totalGuardadoCentavos;
    }
  }

  Presupuesto copyWith({
    String? id,
    String? folio,
    bool? folioTemporal,
    DateTime? fecha,
    EstadoPresupuesto? estado,
    Map<String, dynamic>? cliente,
    Map<String, dynamic>? negocio,
    TipoTrabajo? tipoTrabajo,
    String? descripcion,
    List<ElementoPresupuesto>? elementos,
    List<CostoAdicional>? adicionales,
    TipoDescuento? tipoDescuento,
    double? descuentoPct,
    int? descuentoMontoCentavos,
    ParametrosCalculo? parametros,
    String? tiempoEntrega,
    int? vigenciaDias,
    String? observaciones,
    String? condiciones,
    List<CambioEstado>? historial,
    String? creadoPor,
    String? creadoPorNombre,
    DateTime? actualizadoEn,
    List<String>? fotosHoja,
  }) =>
      Presupuesto(
        id: id ?? this.id,
        folio: folio ?? this.folio,
        folioTemporal: folioTemporal ?? this.folioTemporal,
        fecha: fecha ?? this.fecha,
        estado: estado ?? this.estado,
        cliente: cliente ?? this.cliente,
        negocio: negocio ?? this.negocio,
        tipoTrabajo: tipoTrabajo ?? this.tipoTrabajo,
        descripcion: descripcion ?? this.descripcion,
        elementos: elementos ?? this.elementos,
        adicionales: adicionales ?? this.adicionales,
        tipoDescuento: tipoDescuento ?? this.tipoDescuento,
        descuentoPct: descuentoPct ?? this.descuentoPct,
        descuentoMontoCentavos:
            descuentoMontoCentavos ?? this.descuentoMontoCentavos,
        parametros: parametros ?? this.parametros,
        tiempoEntrega: tiempoEntrega ?? this.tiempoEntrega,
        vigenciaDias: vigenciaDias ?? this.vigenciaDias,
        observaciones: observaciones ?? this.observaciones,
        condiciones: condiciones ?? this.condiciones,
        historial: historial ?? this.historial,
        motivoRechazo: motivoRechazo,
        creadoPor: creadoPor ?? this.creadoPor,
        creadoPorNombre: creadoPorNombre ?? this.creadoPorNombre,
        actualizadoEn: actualizadoEn ?? this.actualizadoEn,
        totalGuardadoCentavos: totalGuardadoCentavos,
        fotosHoja: fotosHoja ?? this.fotosHoja,
      );

  factory Presupuesto.desdeMapa(String id, Map<String, dynamic> m) =>
      Presupuesto(
        id: id,
        folio: Leer.texto(m['folio']),
        folioTemporal: Leer.booleano(m['folioTemporal']),
        fecha: Fechas.leerOAhora(m['fecha']),
        estado: EstadoPresupuesto.desde(m['estado'] as String?),
        cliente: Leer.mapa(m['cliente']),
        negocio: Leer.mapa(m['negocio']),
        tipoTrabajo: TipoTrabajo.desde(m['tipoTrabajo'] as String?),
        descripcion: Leer.texto(m['descripcion']),
        elementos: Leer.listaMapas(m['elementos'])
            .map(ElementoPresupuesto.desdeMapa)
            .toList(),
        adicionales: Leer.listaMapas(m['adicionales'])
            .map(CostoAdicional.desdeMapa)
            .toList(),
        tipoDescuento: TipoDescuento.desde(m['tipoDescuento'] as String?),
        descuentoPct: Leer.decimal(m['descuentoPct']),
        descuentoMontoCentavos: Leer.entero(m['descuentoMontoCentavos']),
        parametros: ParametrosCalculo.desdeMapa(Leer.mapa(m['parametros'])),
        tiempoEntrega: Leer.texto(m['tiempoEntrega']),
        vigenciaDias: Leer.entero(m['vigenciaDias'], 15),
        observaciones: Leer.texto(m['observaciones']),
        condiciones: Leer.texto(m['condiciones']),
        historial: Leer.listaMapas(m['historial'])
            .map(CambioEstado.desdeMapa)
            .toList(),
        motivoRechazo: MotivoRechazo.desde(m['motivoRechazo'] as String?),
        creadoPor: Leer.texto(m['creadoPor']),
        creadoPorNombre: Leer.texto(m['creadoPorNombre']),
        actualizadoEn: Fechas.leerOAhora(m['actualizadoEn']),
        totalGuardadoCentavos: Leer.entero(m['totalCentavos']),
        fotosHoja: [
          for (final f in (m['fotosHoja'] as List?) ?? const [])
            if (f is String) f,
        ],
      );

  /// Incluye los importes calculados (en centavos) como evidencia.
  Map<String, dynamic> aMapa() {
    final r = resultado;
    return {
      'folio': folio,
      'folioTemporal': folioTemporal,
      'fecha': Fechas.aTimestamp(fecha),
      'estado': estado.valor,
      'cliente': cliente,
      'clienteId': clienteId,
      'clienteNombreBusqueda': clienteNombre.toLowerCase(),
      'negocio': negocio,
      'tipoTrabajo': tipoTrabajo.valor,
      'descripcion': descripcion.trim(),
      'elementos': [
        for (var i = 0; i < elementos.length; i++)
          {...elementos[i].aMapa(), 'resultado': r.elementos[i].aMapa()},
      ],
      'adicionales': [for (final a in adicionales) a.aMapa()],
      'tipoDescuento': tipoDescuento.valor,
      'descuentoPct': descuentoPct,
      'descuentoMontoCentavos': descuentoMontoCentavos,
      'parametros': parametros.aMapa(),
      'totales': r.aMapa(),
      'totalCentavos': r.total,
      'tiempoEntrega': tiempoEntrega,
      'vigenciaDias': vigenciaDias,
      'observaciones': observaciones.trim(),
      'condiciones': condiciones.trim(),
      'historial': [for (final h in historial) h.aMapa()],
      'motivoRechazo': motivoRechazo?.valor,
      'creadoPor': creadoPor,
      'creadoPorNombre': creadoPorNombre,
      'actualizadoEn': Fechas.aTimestamp(actualizadoEn),
      'fotosHoja': fotosHoja,
    };
  }
}

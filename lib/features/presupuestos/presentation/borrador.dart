import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../configuracion/domain/configuracion_negocio.dart';
import '../domain/presupuesto.dart';

/// Estado del flujo de 4 pasos. Inmutable: cada cambio crea una copia, se
/// recalcula el total y se guarda automáticamente.
class BorradorPresupuesto {
  const BorradorPresupuesto({
    this.presupuestoId,
    this.folio = '',
    required this.fecha,
    this.cliente,
    this.tipoTrabajo = TipoTrabajo.ventanas,
    this.descripcion = '',
    this.elementos = const [],
    this.adicionales = const [],
    this.tipoDescuento = TipoDescuento.porcentaje,
    this.descuentoPct = 0,
    this.descuentoMontoCentavos = 0,
    required this.parametros,
    required this.negocio,
    required this.tiempoEntrega,
    required this.vigenciaDias,
    this.observaciones = '',
    required this.condiciones,
    this.fotosHoja = const [],
  });

  /// null si aún no se guarda en Firestore.
  final String? presupuestoId;
  final String folio;
  final DateTime fecha;
  final Map<String, dynamic>? cliente;
  final TipoTrabajo tipoTrabajo;
  final String descripcion;
  final List<ElementoPresupuesto> elementos;
  final List<CostoAdicional> adicionales;
  final TipoDescuento tipoDescuento;
  final double descuentoPct;
  final int descuentoMontoCentavos;
  final ParametrosCalculo parametros;
  final Map<String, dynamic> negocio;
  final String tiempoEntrega;
  final int vigenciaDias;
  final String observaciones;
  final String condiciones;

  /// Fotos de la hoja de medidas del cliente.
  final List<String> fotosHoja;

  factory BorradorPresupuesto.nuevo(ConfiguracionNegocio c) => BorradorPresupuesto(
        fecha: DateTime.now(),
        parametros: c.parametros,
        negocio: c.snapshotNegocio(),
        tiempoEntrega: c.tiempoEntrega,
        vigenciaDias: c.vigenciaDias,
        condiciones: c.condiciones,
      );

  factory BorradorPresupuesto.desde(Presupuesto p) => BorradorPresupuesto(
        presupuestoId: p.id.isEmpty ? null : p.id,
        folio: p.folio,
        fecha: p.fecha,
        cliente: p.cliente,
        tipoTrabajo: p.tipoTrabajo,
        descripcion: p.descripcion,
        elementos: p.elementos,
        adicionales: p.adicionales,
        tipoDescuento: p.tipoDescuento,
        descuentoPct: p.descuentoPct,
        descuentoMontoCentavos: p.descuentoMontoCentavos,
        parametros: p.parametros,
        negocio: p.negocio,
        tiempoEntrega: p.tiempoEntrega,
        vigenciaDias: p.vigenciaDias,
        observaciones: p.observaciones,
        condiciones: p.condiciones,
        fotosHoja: p.fotosHoja,
      );

  /// Copia de otra cotización como NUEVA (sin id ni folio, con fecha de
  /// hoy): mismo cliente y piezas para cambiar el vidrio o las medidas.
  factory BorradorPresupuesto.copiaDe(Presupuesto p) => BorradorPresupuesto(
        fecha: DateTime.now(),
        cliente: p.cliente,
        tipoTrabajo: p.tipoTrabajo,
        descripcion: p.descripcion,
        elementos: p.elementos,
        adicionales: p.adicionales,
        tipoDescuento: p.tipoDescuento,
        descuentoPct: p.descuentoPct,
        descuentoMontoCentavos: p.descuentoMontoCentavos,
        parametros: p.parametros,
        negocio: p.negocio,
        tiempoEntrega: p.tiempoEntrega,
        vigenciaDias: p.vigenciaDias,
        observaciones: p.observaciones,
        condiciones: p.condiciones,
        fotosHoja: p.fotosHoja,
      );

  bool get vacio => cliente == null && elementos.isEmpty && fotosHoja.isEmpty;

  ResultadoPresupuesto get resultado {
    try {
      return const CalculadoraPresupuesto().calcular(
        elementos: [for (final e in elementos) e.calculo],
        parametros: parametros,
        adicionalesCentavos: [for (final a in adicionales) a.montoCentavos],
        tipoDescuento: tipoDescuento,
        descuentoPct: descuentoPct,
        descuentoMontoCentavos: descuentoMontoCentavos,
      );
    } on ErrorCalculo {
      return ResultadoPresupuesto.vacio;
    }
  }

  /// Error del descuento, o null. [maximoPct] es null para el administrador.
  String? errorDescuento(double? maximoPct) {
    final r = resultado;
    return CalculadoraPresupuesto.validarDescuento(
      tipo: tipoDescuento,
      porcentaje: descuentoPct,
      montoCentavos: descuentoMontoCentavos,
      baseCentavos: r.subtotalAntesDescuento,
      maximoPct: maximoPct,
    );
  }

  /// Qué falta para poder guardar, por paso.
  List<String> errores(double? maximoDescuentoPct) => [
        if (cliente == null) 'Elige un cliente (paso 1)',
        if (elementos.isEmpty) 'Agrega al menos un elemento (paso 2)',
        for (var i = 0; i < elementos.length; i++)
          ...CalculadoraPresupuesto.validarElemento(elementos[i].calculo, parametros)
              .map((e) => 'Elemento ${i + 1}: $e'),
        ?errorDescuento(maximoDescuentoPct),
        if (vigenciaDias < 1) 'La vigencia debe ser de al menos 1 día',
      ];

  Presupuesto aPresupuesto({required String creadoPor, String creadoPorNombre = ''}) =>
      Presupuesto(
        id: presupuestoId ?? '',
        folio: folio,
        fecha: fecha,
        estado: EstadoPresupuesto.borrador,
        cliente: cliente ?? const {},
        negocio: negocio,
        tipoTrabajo: tipoTrabajo,
        descripcion: descripcion,
        elementos: elementos,
        adicionales: adicionales,
        tipoDescuento: tipoDescuento,
        descuentoPct: descuentoPct,
        descuentoMontoCentavos: descuentoMontoCentavos,
        parametros: parametros,
        tiempoEntrega: tiempoEntrega,
        vigenciaDias: vigenciaDias,
        observaciones: observaciones,
        condiciones: condiciones,
        fotosHoja: fotosHoja,
        creadoPor: creadoPor,
        creadoPorNombre: creadoPorNombre,
        actualizadoEn: DateTime.now(),
      );

  BorradorPresupuesto copyWith({
    String? presupuestoId,
    String? folio,
    Map<String, dynamic>? cliente,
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
    List<String>? fotosHoja,
  }) =>
      BorradorPresupuesto(
        presupuestoId: presupuestoId ?? this.presupuestoId,
        folio: folio ?? this.folio,
        fecha: fecha,
        cliente: cliente ?? this.cliente,
        tipoTrabajo: tipoTrabajo ?? this.tipoTrabajo,
        descripcion: descripcion ?? this.descripcion,
        elementos: elementos ?? this.elementos,
        adicionales: adicionales ?? this.adicionales,
        tipoDescuento: tipoDescuento ?? this.tipoDescuento,
        descuentoPct: descuentoPct ?? this.descuentoPct,
        descuentoMontoCentavos:
            descuentoMontoCentavos ?? this.descuentoMontoCentavos,
        parametros: parametros ?? this.parametros,
        negocio: negocio,
        tiempoEntrega: tiempoEntrega ?? this.tiempoEntrega,
        vigenciaDias: vigenciaDias ?? this.vigenciaDias,
        observaciones: observaciones ?? this.observaciones,
        condiciones: condiciones ?? this.condiciones,
        fotosHoja: fotosHoja ?? this.fotosHoja,
      );

  /// Copia sin cliente (botón "Cambiar" del paso 1).
  BorradorPresupuesto sinCliente() => BorradorPresupuesto(
        presupuestoId: presupuestoId,
        folio: folio,
        fecha: fecha,
        tipoTrabajo: tipoTrabajo,
        descripcion: descripcion,
        elementos: elementos,
        adicionales: adicionales,
        tipoDescuento: tipoDescuento,
        descuentoPct: descuentoPct,
        descuentoMontoCentavos: descuentoMontoCentavos,
        parametros: parametros,
        negocio: negocio,
        tiempoEntrega: tiempoEntrega,
        vigenciaDias: vigenciaDias,
        observaciones: observaciones,
        condiciones: condiciones,
        fotosHoja: fotosHoja,
      );

  // ---------------- Copia local (para no perder datos) ----------------

  Map<String, dynamic> aJson() => {
        'presupuestoId': presupuestoId,
        'folio': folio,
        'fecha': fecha.toIso8601String(),
        'cliente': cliente,
        'tipoTrabajo': tipoTrabajo.valor,
        'descripcion': descripcion,
        'elementos': [for (final e in elementos) e.aMapa()],
        'adicionales': [for (final a in adicionales) a.aMapa()],
        'tipoDescuento': tipoDescuento.valor,
        'descuentoPct': descuentoPct,
        'descuentoMontoCentavos': descuentoMontoCentavos,
        'parametros': parametros.aMapa(),
        'negocio': negocio,
        'tiempoEntrega': tiempoEntrega,
        'vigenciaDias': vigenciaDias,
        'observaciones': observaciones,
        'condiciones': condiciones,
        'fotosHoja': fotosHoja,
      };

  factory BorradorPresupuesto.desdeJson(Map<String, dynamic> j) {
    // Reutiliza la lectura tolerante del modelo de Firestore.
    final p = Presupuesto.desdeMapa(j['presupuestoId'] as String? ?? '', {
      ...j,
      'fecha': DateTime.tryParse(j['fecha'] as String? ?? '') ?? DateTime.now(),
    });
    return BorradorPresupuesto.desde(p);
  }
}

/// Guarda y recupera el borrador local de un presupuesto NUEVO.
class BorradorLocal {
  BorradorLocal(this._prefs, {required String uid, required String negocioId})
      : _clave = 'borrador_presupuesto_${negocioId}_$uid';

  final SharedPreferences? _prefs;
  final String _clave;

  BorradorPresupuesto? leer() {
    final t = _prefs?.getString(_clave);
    if (t == null) return null;
    try {
      return BorradorPresupuesto.desdeJson(
          Map<String, dynamic>.from(jsonDecode(t) as Map<Object?, Object?>));
    } catch (_) {
      return null;
    }
  }

  Future<void> guardar(BorradorPresupuesto b) async {
    if (b.vacio) return;
    await _prefs?.setString(_clave, jsonEncode(b.aJson()));
  }

  Future<void> borrar() async => _prefs?.remove(_clave);
}

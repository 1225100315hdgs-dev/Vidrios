import '../utilidades/dinero.dart';

// Motor de cálculo en Dart PURO (sin Flutter ni Firebase) para probarlo con
// pruebas unitarias. Todo el dinero va en CENTAVOS (int).
//
// Orden FIJO de operaciones (especificación 2.0, sección 7.4):
//  Por elemento
//   1. Área por pieza (m²)      = alto cm × ancho cm / 10,000
//      Medidas cobrables        = cada medida redondeada HACIA ARRIBA al
//                                 múltiplo de "redondeo" (si es > 0)
//   2. Área cobrable por pieza  = máximo(área con medidas cobrables,
//                                        área mínima)
//   3. Área con desperdicio     = área cobrable × (1 + % desperdicio)
//   4. Costo del vidrio         = área con desperdicio × cantidad × precio m²
//   5. Procesados               = perímetro m × cantidad × precio ml (si se
//                                 pulen cantos) + perforaciones × precio
//   6. Mano de obra             = por pieza: tarifa × cantidad
//                                 por m²:    tarifa × área por pieza × cantidad
//                                 fija:      tarifa
//   7. Subtotal                 = vidrio + procesados + accesorios + mano de obra
//  Por presupuesto
//   8. Suma de elementos
//   9. + costos adicionales
//  10. + margen % (una sola vez, sobre suma + adicionales)
//  11. − descuento (% o monto; con tope)
//  12. = base gravable
//  13. + IVA = base × % IVA (si está activado)
//  14. = TOTAL
//
// Cada importe se redondea a centavo entero ("medio hacia arriba") en el
// paso donde se calcula, y los siguientes pasos trabajan con esos enteros.

enum ModoManoObra {
  porPieza('por_pieza', 'Por pieza'),
  porM2('por_m2', 'Por m²'),
  fijo('fijo', 'Importe fijo');

  const ModoManoObra(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static ModoManoObra desde(String? v) => ModoManoObra.values
      .firstWhere((m) => m.valor == v, orElse: () => ModoManoObra.fijo);
}

enum TipoDescuento {
  porcentaje('porcentaje', '%'),
  monto('monto', r'$');

  const TipoDescuento(this.valor, this.etiqueta);
  final String valor;
  final String etiqueta;

  static TipoDescuento desde(String? v) => TipoDescuento.values
      .firstWhere((t) => t.valor == v, orElse: () => TipoDescuento.porcentaje);
}

/// Parámetros del negocio que se congelan en cada presupuesto.
class ParametrosCalculo {
  const ParametrosCalculo({
    this.desperdicioPct = 0,
    this.areaMinimaM2 = 0,
    this.margenPct = 0,
    this.aplicaIva = false,
    this.ivaPct = 16,
    this.medidaMaximaCm = 400,
    this.redondeoCm = 0,
  });

  final double desperdicioPct;
  final double areaMinimaM2;
  final double margenPct;
  final bool aplicaIva;
  final double ivaPct;

  /// Medida máxima permitida (detecta errores como escribir 1200 por 120).
  final double medidaMaximaCm;

  /// Cada medida se cobra redondeada hacia arriba a este múltiplo en cm
  /// (0 = se cobra la medida exacta). Ej.: con 5, 92 cm se cobran como 95.
  final double redondeoCm;

  /// Medida que se cobra (redondeada hacia arriba si hay redondeo).
  double medidaCobrable(double cm) {
    if (redondeoCm <= 0 || cm <= 0) return cm;
    // La tolerancia evita que 95.0000001 suba a 100 por el punto flotante.
    final pasos = ((cm - 1e-9) / redondeoCm).ceil();
    return pasos * redondeoCm;
  }

  /// Reglas en una línea, para que el administrador sepa qué se cobra.
  String resumenReglas() {
    final partes = <String>[
      redondeoCm > 0
          ? 'Medidas al múltiplo de ${Numero.corto(redondeoCm)} cm'
          : 'Medidas exactas',
      if (areaMinimaM2 > 0) 'mínimo ${Numero.corto(areaMinimaM2)} m² por pieza',
      if (desperdicioPct > 0) '+${Numero.corto(desperdicioPct)}% desperdicio',
      if (margenPct > 0) '+${Numero.corto(margenPct)}% cargo',
      'máx. ${Numero.corto(medidaMaximaCm)} cm',
    ];
    return partes.join(' · ');
  }

  ParametrosCalculo copyWith({
    double? desperdicioPct,
    double? areaMinimaM2,
    double? margenPct,
    bool? aplicaIva,
    double? ivaPct,
    double? medidaMaximaCm,
    double? redondeoCm,
  }) =>
      ParametrosCalculo(
        desperdicioPct: desperdicioPct ?? this.desperdicioPct,
        areaMinimaM2: areaMinimaM2 ?? this.areaMinimaM2,
        margenPct: margenPct ?? this.margenPct,
        aplicaIva: aplicaIva ?? this.aplicaIva,
        ivaPct: ivaPct ?? this.ivaPct,
        medidaMaximaCm: medidaMaximaCm ?? this.medidaMaximaCm,
        redondeoCm: redondeoCm ?? this.redondeoCm,
      );

  Map<String, dynamic> aMapa() => {
        'desperdicioPct': desperdicioPct,
        'areaMinimaM2': areaMinimaM2,
        'margenPct': margenPct,
        'aplicaIva': aplicaIva,
        'ivaPct': ivaPct,
        'medidaMaximaCm': medidaMaximaCm,
        'redondeoCm': redondeoCm,
      };

  factory ParametrosCalculo.desdeMapa(Map<String, dynamic> m) {
    double d(String k, double porDefecto) =>
        (m[k] is num) ? (m[k] as num).toDouble() : porDefecto;
    return ParametrosCalculo(
      desperdicioPct: d('desperdicioPct', 0),
      areaMinimaM2: d('areaMinimaM2', 0),
      margenPct: d('margenPct', 0),
      aplicaIva: m['aplicaIva'] == true,
      ivaPct: d('ivaPct', 16),
      medidaMaximaCm: d('medidaMaximaCm', 400),
      redondeoCm: d('redondeoCm', 0),
    );
  }
}

/// Accesorio dentro de un elemento (precio copiado del catálogo).
class AccesorioCalculo {
  const AccesorioCalculo({
    required this.nombre,
    required this.precioCentavos,
    required this.cantidad,
  });

  final String nombre;
  final int precioCentavos;

  /// Cantidad total para el elemento.
  final int cantidad;

  int get importe => precioCentavos * cantidad;
}

/// Datos de entrada de un elemento (lo único que se usa para calcular).
class ElementoCalculo {
  const ElementoCalculo({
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
  });

  final double altoCm;
  final double anchoCm;
  final int cantidad;
  final int precioM2Centavos;
  final List<AccesorioCalculo> accesorios;
  final ModoManoObra modoManoObra;
  final int tarifaManoObraCentavos;
  final bool pulirCantos;
  final int precioPulidoMlCentavos;

  /// Perforaciones y destajes: total del elemento.
  final int perforaciones;
  final int precioPerforacionCentavos;
}

class ResultadoElemento {
  const ResultadoElemento({
    required this.altoCobrableCm,
    required this.anchoCobrableCm,
    required this.areaPiezaM2,
    required this.areaCobrablePiezaM2,
    required this.areaConDesperdicioPiezaM2,
    required this.areaTotalM2,
    required this.perimetroPiezaM,
    required this.vidrio,
    required this.procesados,
    required this.accesorios,
    required this.manoObra,
    required this.subtotal,
  });

  /// Medidas con las que se cobró (iguales a las reales si no hay redondeo).
  final double altoCobrableCm;
  final double anchoCobrableCm;
  final double areaPiezaM2;
  final double areaCobrablePiezaM2;
  final double areaConDesperdicioPiezaM2;

  /// Área real total (pieza × cantidad), para reportes.
  final double areaTotalM2;
  final double perimetroPiezaM;
  final int vidrio;
  final int procesados;
  final int accesorios;
  final int manoObra;
  final int subtotal;

  /// Explicación del cobro del vidrio, p. ej.
  /// "Se cobra 95 × 60 cm (ancho × alto) · 0.5700 m² · +5% desp. = 0.5985 m²
  /// por pieza".
  String explicacion(ParametrosCalculo p) {
    final partes = <String>[
      'Se cobra ${Numero.medida(anchoCobrableCm)} × ${Numero.medida(altoCobrableCm)} cm',
      if (areaCobrablePiezaM2 > altoCobrableCm * anchoCobrableCm / 10000 + 1e-9)
        'mínimo ${Numero.area(areaCobrablePiezaM2)}'
      else
        Numero.area(areaCobrablePiezaM2),
      if (p.desperdicioPct > 0)
        '+${Numero.corto(p.desperdicioPct)}% desp. = '
            '${Numero.area(areaConDesperdicioPiezaM2)}',
    ];
    return '${partes.join(' · ')} por pieza';
  }

  Map<String, dynamic> aMapa() => {
        'altoCobrableCm': altoCobrableCm,
        'anchoCobrableCm': anchoCobrableCm,
        'areaPiezaM2': areaPiezaM2,
        'areaCobrablePiezaM2': areaCobrablePiezaM2,
        'areaTotalM2': areaTotalM2,
        'vidrio': vidrio,
        'procesados': procesados,
        'accesorios': accesorios,
        'manoObra': manoObra,
        'subtotal': subtotal,
      };
}

class ResultadoPresupuesto {
  const ResultadoPresupuesto({
    required this.elementos,
    required this.sumaElementos,
    required this.adicionales,
    required this.margen,
    required this.subtotalAntesDescuento,
    required this.descuento,
    required this.baseGravable,
    required this.iva,
    required this.total,
  });

  static const vacio = ResultadoPresupuesto(
    elementos: [],
    sumaElementos: 0,
    adicionales: 0,
    margen: 0,
    subtotalAntesDescuento: 0,
    descuento: 0,
    baseGravable: 0,
    iva: 0,
    total: 0,
  );

  final List<ResultadoElemento> elementos;
  final int sumaElementos;
  final int adicionales;
  final int margen;
  final int subtotalAntesDescuento;
  final int descuento;
  final int baseGravable;
  final int iva;
  final int total;

  Map<String, dynamic> aMapa() => {
        'sumaElementos': sumaElementos,
        'adicionales': adicionales,
        'margen': margen,
        'subtotalAntesDescuento': subtotalAntesDescuento,
        'descuento': descuento,
        'baseGravable': baseGravable,
        'iva': iva,
        'total': total,
      };
}

/// Error de validación con todos los mensajes para mostrar.
class ErrorCalculo implements Exception {
  const ErrorCalculo(this.errores);
  final List<String> errores;
  @override
  String toString() => errores.join('\n');
}

class CalculadoraPresupuesto {
  const CalculadoraPresupuesto();

  static List<String> validarElemento(ElementoCalculo e, ParametrosCalculo p) {
    final err = <String>[];
    if (e.altoCm <= 0) err.add('El alto debe ser mayor que cero');
    if (e.anchoCm <= 0) err.add('El ancho debe ser mayor que cero');
    if (e.altoCm > p.medidaMaximaCm || e.anchoCm > p.medidaMaximaCm) {
      err.add('Ninguna medida puede pasar de '
          '${Numero.corto(p.medidaMaximaCm)} cm');
    }
    if (e.cantidad < 1) err.add('La cantidad debe ser 1 o más');
    if (e.precioM2Centavos < 0) err.add('El precio por m² no puede ser negativo');
    if (e.tarifaManoObraCentavos < 0) {
      err.add('La mano de obra no puede ser negativa');
    }
    if (e.perforaciones < 0 ||
        e.precioPerforacionCentavos < 0 ||
        e.precioPulidoMlCentavos < 0) {
      err.add('Los procesados no pueden ser negativos');
    }
    for (final a in e.accesorios) {
      if (a.cantidad < 1 || a.precioCentavos < 0) {
        err.add('Revisa el accesorio "${a.nombre}"');
      }
    }
    return err;
  }

  static List<String> validarParametros(ParametrosCalculo p) {
    final err = <String>[];
    if (p.desperdicioPct < 0 || p.desperdicioPct > 100) {
      err.add('El desperdicio debe estar entre 0 y 100%');
    }
    if (p.areaMinimaM2 < 0) err.add('El área mínima no puede ser negativa');
    if (p.margenPct < 0) err.add('El margen no puede ser negativo');
    if (p.ivaPct < 0 || p.ivaPct > 100) err.add('El IVA debe estar entre 0 y 100%');
    if (p.medidaMaximaCm <= 0) err.add('La medida máxima debe ser mayor que cero');
    if (p.redondeoCm < 0 || p.redondeoCm > 50) {
      err.add('El redondeo debe estar entre 0 y 50 cm');
    }
    return err;
  }

  /// Valida el descuento contra el máximo permitido.
  /// [maximoPct] es null para el administrador (sin tope propio).
  static String? validarDescuento({
    required TipoDescuento tipo,
    required double porcentaje,
    required int montoCentavos,
    required int baseCentavos,
    required double? maximoPct,
  }) {
    if (porcentaje < 0 || montoCentavos < 0) {
      return 'El descuento no puede ser negativo';
    }
    final pct = tipo == TipoDescuento.porcentaje
        ? porcentaje
        : (baseCentavos <= 0
            ? (montoCentavos > 0 ? 100.0 : 0.0)
            : montoCentavos * 100 / baseCentavos);
    if (pct > 100 + 1e-9) return 'El descuento no puede pasar del 100%';
    if (maximoPct != null && pct > maximoPct + 1e-9) {
      return 'Tu descuento máximo es ${Numero.corto(maximoPct)}%';
    }
    return null;
  }

  static double areaM2(double altoCm, double anchoCm) => altoCm * anchoCm / 10000;

  /// Avisos que NO impiden guardar, pero que suelen ser errores de captura.
  static List<String> advertencias(ElementoCalculo e, ParametrosCalculo p) {
    final av = <String>[];
    for (final (nombre, cm) in [('alto', e.altoCm), ('ancho', e.anchoCm)]) {
      if (cm > 0 && cm < 10) {
        av.add('El $nombre es de ${Numero.corto(cm)} cm. ¿Lo escribiste en '
            'metros? ${Numero.corto(cm)} m = ${Numero.corto(cm * 100)} cm');
      }
    }
    if (e.altoCm > 0 && e.anchoCm > 0) {
      final mayor = e.altoCm > e.anchoCm ? e.altoCm : e.anchoCm;
      final menor = e.altoCm > e.anchoCm ? e.anchoCm : e.altoCm;
      if (mayor / menor >= 12) {
        av.add('Proporción poco común (${Numero.medida(e.anchoCm)} × '
            '${Numero.medida(e.altoCm)} cm). Revisa que no falte o sobre un dígito');
      }
      if (areaM2(e.altoCm, e.anchoCm) > 6) {
        av.add('Pieza de más de 6 m². Confirma que el vidrio se fabrica en '
            'ese tamaño');
      }
    }
    if (e.precioM2Centavos == 0) av.add('El precio del vidrio está en \$0');
    return av;
  }

  ResultadoElemento calcularElemento(ElementoCalculo e, ParametrosCalculo p) {
    final errores = validarElemento(e, p);
    if (errores.isNotEmpty) throw ErrorCalculo(errores);

    final areaPieza = areaM2(e.altoCm, e.anchoCm); // 1
    final altoCob = p.medidaCobrable(e.altoCm);
    final anchoCob = p.medidaCobrable(e.anchoCm);
    final areaRedondeada = areaM2(altoCob, anchoCob);
    final areaCobrable =
        areaRedondeada < p.areaMinimaM2 ? p.areaMinimaM2 : areaRedondeada; // 2
    final areaDesp = areaCobrable * (1 + p.desperdicioPct / 100); // 3

    // El dinero se calcula con enteros (milímetros, mm² y centésimas de
    // porcentaje) para que sea EXACTO: sin errores de punto flotante como
    // 0.1 + 0.2 = 0.30000000000000004. Las áreas en double son solo para
    // mostrar.
    final cobMm2 = _Exacto.mm(altoCob) * _Exacto.mm(anchoCob);
    final minMm2 = (p.areaMinimaM2 * 1e6).round();
    final areaCobMm2 = cobMm2 < minMm2 ? minMm2 : cobMm2;
    final vidrio = _Exacto.dividir(
      BigInt.from(areaCobMm2) *
          BigInt.from(e.cantidad) *
          BigInt.from(e.precioM2Centavos) *
          BigInt.from(10000 + _Exacto.bp(p.desperdicioPct)),
      BigInt.from(10000000000), // mm² → m² (10⁶) × centésimas de % (10⁴)
    ); // 4

    final perimetro = 2 * (e.altoCm + e.anchoCm) / 100;
    final perimetroMm = 2 * (_Exacto.mm(e.altoCm) + _Exacto.mm(e.anchoCm));
    final pulido = e.pulirCantos
        ? _Exacto.dividir(
            BigInt.from(perimetroMm) * BigInt.from(e.cantidad) * BigInt.from(e.precioPulidoMlCentavos),
            BigInt.from(1000))
        : 0;
    final procesados =
        pulido + e.perforaciones * e.precioPerforacionCentavos; // 5

    final accesorios = e.accesorios.fold<int>(0, (s, a) => s + a.importe);

    final manoObra = switch (e.modoManoObra) {
      ModoManoObra.porPieza => e.tarifaManoObraCentavos * e.cantidad,
      ModoManoObra.porM2 => _Exacto.dividir(
          BigInt.from(e.tarifaManoObraCentavos) *
              BigInt.from(_Exacto.mm(e.altoCm) * _Exacto.mm(e.anchoCm)) *
              BigInt.from(e.cantidad),
          BigInt.from(1000000)),
      ModoManoObra.fijo => e.tarifaManoObraCentavos,
    }; // 6

    return ResultadoElemento(
      altoCobrableCm: altoCob,
      anchoCobrableCm: anchoCob,
      areaPiezaM2: areaPieza,
      areaCobrablePiezaM2: areaCobrable,
      areaConDesperdicioPiezaM2: areaDesp,
      areaTotalM2: areaPieza * e.cantidad,
      perimetroPiezaM: perimetro,
      vidrio: vidrio,
      procesados: procesados,
      accesorios: accesorios,
      manoObra: manoObra,
      subtotal: vidrio + procesados + accesorios + manoObra, // 7
    );
  }

  ResultadoPresupuesto calcular({
    required List<ElementoCalculo> elementos,
    required ParametrosCalculo parametros,
    List<int> adicionalesCentavos = const [],
    TipoDescuento tipoDescuento = TipoDescuento.porcentaje,
    double descuentoPct = 0,
    int descuentoMontoCentavos = 0,
  }) {
    final errP = validarParametros(parametros);
    if (errP.isNotEmpty) throw ErrorCalculo(errP);
    if (adicionalesCentavos.any((a) => a < 0)) {
      throw const ErrorCalculo(['Los costos adicionales no pueden ser negativos']);
    }
    if (descuentoPct < 0 || descuentoMontoCentavos < 0) {
      throw const ErrorCalculo(['El descuento no puede ser negativo']);
    }

    final res = [for (final e in elementos) calcularElemento(e, parametros)];
    final suma = res.fold<int>(0, (s, r) => s + r.subtotal); // 8
    final adicionales = adicionalesCentavos.fold<int>(0, (s, a) => s + a); // 9
    final margen = _Exacto.porcentaje(suma + adicionales, parametros.margenPct); // 10
    final antes = suma + adicionales + margen;

    var descuento = tipoDescuento == TipoDescuento.porcentaje
        ? _Exacto.porcentaje(antes, descuentoPct)
        : descuentoMontoCentavos; // 11
    if (descuento > antes) descuento = antes;

    final base = antes - descuento; // 12
    final iva = parametros.aplicaIva
        ? _Exacto.porcentaje(base, parametros.ivaPct)
        : 0; // 13

    return ResultadoPresupuesto(
      elementos: res,
      sumaElementos: suma,
      adicionales: adicionales,
      margen: margen,
      subtotalAntesDescuento: antes,
      descuento: descuento,
      baseGravable: base,
      iva: iva,
      total: base + iva, // 14
    );
  }
}

/// Aritmética exacta para el dinero: medidas en milímetros enteros,
/// porcentajes en centésimas enteras y divisiones redondeadas al centavo
/// (las mitades hacia arriba, como se cobra en mostrador).
class _Exacto {
  _Exacto._();

  /// Centímetros a milímetros enteros (el vidrio se corta al milímetro).
  static int mm(double cm) => (cm * 10).round();

  /// Porcentaje a centésimas enteras: 16 % → 1600; 7.5 % → 750.
  static int bp(double pct) => (pct * 100).round();

  /// num / den redondeado al entero más cercano; las mitades se alejan de 0.
  static int dividir(BigInt numerador, BigInt denominador) {
    if (denominador == BigInt.zero) return 0;
    final negativo = numerador.isNegative != denominador.isNegative;
    final n = numerador.abs();
    final d = denominador.abs();
    final r = (n * BigInt.two + d) ~/ (d * BigInt.two);
    return (negativo ? -r : r).toInt();
  }

  /// [pct] por ciento de [base] centavos, redondeado al centavo.
  static int porcentaje(int base, double pct) =>
      dividir(BigInt.from(base) * BigInt.from(bp(pct)), BigInt.from(10000));
}

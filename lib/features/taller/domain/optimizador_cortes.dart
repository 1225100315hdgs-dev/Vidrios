import '../../presupuestos/domain/presupuesto.dart';

/// Pieza que se va a cortar (medidas en cm).
class PiezaCorte {
  const PiezaCorte({required this.etiqueta, required this.anchoCm, required this.altoCm});
  final String etiqueta;
  final double anchoCm;
  final double altoCm;
  double get areaCm2 => anchoCm * altoCm;
}

/// Pieza ya colocada en una hoja (posición desde la esquina superior izquierda).
class Colocacion {
  const Colocacion({
    required this.pieza,
    required this.x,
    required this.y,
    required this.ancho,
    required this.alto,
    required this.girada,
  });
  final PiezaCorte pieza;
  final double x;
  final double y;
  final double ancho;
  final double alto;

  /// true si se giró 90° para que cupiera mejor.
  final bool girada;
}

class HojaCortada {
  HojaCortada(this.anchoCm, this.altoCm);
  final double anchoCm;
  final double altoCm;
  final List<Colocacion> piezas = [];
  final List<_Libre> _libres = [];

  double get areaCm2 => anchoCm * altoCm;
  double get usadoCm2 => piezas.fold(0, (s, p) => s + p.pieza.areaCm2);
  double get aprovechamiento => areaCm2 == 0 ? 0 : usadoCm2 / areaCm2;
}

class _Libre {
  _Libre(this.x, this.y, this.w, this.h);
  final double x, y, w, h;
}

/// Plan de corte de un material.
class PlanCorte {
  const PlanCorte({
    required this.material,
    required this.hojas,
    required this.noCaben,
    required this.hojaAncho,
    required this.hojaAlto,
  });
  final String material;
  final List<HojaCortada> hojas;

  /// Piezas más grandes que la hoja (se piden por separado).
  final List<PiezaCorte> noCaben;
  final double hojaAncho;
  final double hojaAlto;

  int get totalPiezas => hojas.fold(0, (s, h) => s + h.piezas.length);

  double get aprovechamiento {
    final area = hojas.fold<double>(0, (s, h) => s + h.areaCm2);
    final usado = hojas.fold<double>(0, (s, h) => s + h.usadoCm2);
    return area == 0 ? 0 : usado / area;
  }

  double get desperdicioM2 => hojas.fold<double>(0, (s, h) => s + h.areaCm2 - h.usadoCm2) / 10000;
}

/// Tamaños de hoja comunes en México (cm).
class TamanoHoja {
  const TamanoHoja(this.nombre, this.ancho, this.alto);
  final String nombre;
  final double ancho;
  final double alto;

  static const comunes = [
    TamanoHoja('180 × 260', 180, 260),
    TamanoHoja('214 × 330', 214, 330),
    TamanoHoja('250 × 360', 250, 360),
    TamanoHoja('225 × 321', 225, 321),
  ];
}

/// Optimizador de cortes tipo guillotina (como se corta el vidrio): acomoda
/// las piezas de mayor a menor en el hueco libre que mejor les queda,
/// probando cada pieza normal y girada, y compara 36 combinaciones de
/// criterios. Es una heurística rápida y determinista; no garantiza el
/// óptimo matemático, pero da planes prácticos para el taller.
class OptimizadorCortes {
  OptimizadorCortes._();

  static List<PlanCorte> desdePresupuesto(
    Presupuesto p, {
    required double hojaAncho,
    required double hojaAlto,
    double separacionCm = 0,
    bool permitirGiro = true,
  }) {
    final porMaterial = <String, List<PiezaCorte>>{};
    for (final e in p.elementos) {
      final material = e.descripcionMaterial.isEmpty ? 'Vidrio' : e.descripcionMaterial;
      for (var i = 0; i < e.cantidad; i++) {
        (porMaterial[material] ??= []).add(
          PiezaCorte(
            etiqueta: e.cantidad > 1 ? '${e.nombre} ${i + 1}' : e.nombre,
            anchoCm: e.anchoCm,
            altoCm: e.altoCm,
          ),
        );
      }
    }
    return [
      for (final m in porMaterial.entries)
        optimizar(
          m.key,
          m.value,
          hojaAncho: hojaAncho,
          hojaAlto: hojaAlto,
          separacionCm: separacionCm,
          permitirGiro: permitirGiro,
        ),
    ];
  }

  /// Prueba varias combinaciones (orden de piezas, criterio de hueco y
  /// dirección del corte) y se queda con la que usa menos hojas y deja las
  /// primeras hojas más llenas.
  static PlanCorte optimizar(
    String material,
    List<PiezaCorte> piezas, {
    required double hojaAncho,
    required double hojaAlto,
    double separacionCm = 0,
    bool permitirGiro = true,
  }) {
    PlanCorte? mejor;
    double? mejorPuntaje;
    for (final orden in _Orden.values) {
      for (final criterio in _Criterio.values) {
        for (final division in _Division.values) {
          final plan = _intentar(
            material,
            piezas,
            hojaAncho: hojaAncho,
            hojaAlto: hojaAlto,
            sep: separacionCm,
            giro: permitirGiro,
            orden: orden,
            criterio: criterio,
            division: division,
          );
          // Menos hojas primero; a igualdad, hojas más llenas (suma de cuadrados).
          final puntaje =
              plan.hojas.length * 1000 -
              plan.hojas.fold<double>(0, (s, h) => s + h.aprovechamiento * h.aprovechamiento);
          if (mejorPuntaje == null || puntaje < mejorPuntaje - 1e-9) {
            mejor = plan;
            mejorPuntaje = puntaje;
          }
        }
      }
    }
    return mejor!;
  }

  static PlanCorte _intentar(
    String material,
    List<PiezaCorte> piezas, {
    required double hojaAncho,
    required double hojaAlto,
    required double sep,
    required bool giro,
    required _Orden orden,
    required _Criterio criterio,
    required _Division division,
  }) {
    final hojas = <HojaCortada>[];
    final noCaben = <PiezaCorte>[];
    double clave(PiezaCorte p) => switch (orden) {
      _Orden.area => p.areaCm2,
      _Orden.ladoMayor => p.anchoCm > p.altoCm ? p.anchoCm : p.altoCm,
      _Orden.perimetro => p.anchoCm + p.altoCm,
    };
    final lista = [...piezas]
      ..sort((a, b) {
        final c = clave(b).compareTo(clave(a));
        return c != 0 ? c : b.areaCm2.compareTo(a.areaCm2);
      });

    bool cabeEnHoja(double w, double h) =>
        (w <= hojaAncho && h <= hojaAlto) || (giro && h <= hojaAncho && w <= hojaAlto);

    for (final pieza in lista) {
      if (pieza.anchoCm <= 0 || pieza.altoCm <= 0) continue;
      if (!cabeEnHoja(pieza.anchoCm, pieza.altoCm)) {
        noCaben.add(pieza);
        continue;
      }
      var colocada = false;
      for (final hoja in hojas) {
        if (_colocar(hoja, pieza, sep, giro, criterio, division)) {
          colocada = true;
          break;
        }
      }
      if (!colocada) {
        final nueva = HojaCortada(hojaAncho, hojaAlto).._libres.add(_Libre(0, 0, hojaAncho, hojaAlto));
        _colocar(nueva, pieza, sep, giro, criterio, division);
        hojas.add(nueva);
      }
    }
    return PlanCorte(material: material, hojas: hojas, noCaben: noCaben, hojaAncho: hojaAncho, hojaAlto: hojaAlto);
  }

  static bool _colocar(HojaCortada hoja, PiezaCorte p, double sep, bool giro, _Criterio criterio, _Division division) {
    _Libre? mejor;
    var mejorValor = double.infinity;
    var mejorGirada = false;
    for (final l in hoja._libres) {
      for (final girada in giro ? [false, true] : [false]) {
        final w = girada ? p.altoCm : p.anchoCm;
        final h = girada ? p.anchoCm : p.altoCm;
        if (w <= l.w + 1e-9 && h <= l.h + 1e-9) {
          final dw = l.w - w;
          final dh = l.h - h;
          final valor = switch (criterio) {
            _Criterio.area => l.w * l.h - w * h,
            _Criterio.ladoCorto => (dw < dh ? dw : dh),
            _Criterio.ladoLargo => (dw > dh ? dw : dh),
          };
          // A igualdad, el hueco más arriba y a la izquierda.
          final desempate = (l.y * 10000 + l.x) * 1e-9;
          if (valor + desempate < mejorValor) {
            mejorValor = valor + desempate;
            mejor = l;
            mejorGirada = girada;
          }
        }
      }
    }
    if (mejor == null) return false;
    final l = mejor;
    final w = mejorGirada ? p.altoCm : p.anchoCm;
    final h = mejorGirada ? p.anchoCm : p.altoCm;
    hoja.piezas.add(Colocacion(pieza: p, x: l.x, y: l.y, ancho: w, alto: h, girada: mejorGirada));
    hoja._libres.remove(l);
    // Lo que sobra a la derecha y abajo, dejando la separación del corte.
    final wc = (w + sep).clamp(0, l.w).toDouble();
    final hc = (h + sep).clamp(0, l.h).toDouble();
    final restoW = l.w - wc;
    final restoH = l.h - hc;
    final horizontal = switch (division) {
      _Division.sobranteCorto => restoW < restoH,
      _Division.sobranteLargo => restoW >= restoH,
      _Division.horizontal => true,
      _Division.vertical => false,
    };
    if (horizontal) {
      // Corte a todo lo ancho: abajo queda la franja completa.
      if (restoW > 0.5) hoja._libres.add(_Libre(l.x + wc, l.y, restoW, hc));
      if (restoH > 0.5) hoja._libres.add(_Libre(l.x, l.y + hc, l.w, restoH));
    } else {
      // Corte a todo lo alto: a la derecha queda la franja completa.
      if (restoW > 0.5) hoja._libres.add(_Libre(l.x + wc, l.y, restoW, l.h));
      if (restoH > 0.5) hoja._libres.add(_Libre(l.x, l.y + hc, wc, restoH));
    }
    return true;
  }

  /// Resumen para mandar al taller.
  static String texto(List<PlanCorte> planes, {String folio = ''}) {
    String cm(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    final b = StringBuffer();
    if (folio.isNotEmpty) b.writeln('Plan de corte $folio');
    for (final plan in planes) {
      b
        ..writeln()
        ..writeln(
          '${plan.material} — ${plan.hojas.length} hoja(s) de '
          '${cm(plan.hojaAncho)} × ${cm(plan.hojaAlto)} · '
          'aprovechamiento ${(plan.aprovechamiento * 100).toStringAsFixed(0)} %',
        );
      for (var i = 0; i < plan.hojas.length; i++) {
        b.writeln('Hoja ${i + 1}:');
        for (final c in plan.hojas[i].piezas) {
          b.writeln(
            '  • ${cm(c.ancho)} × ${cm(c.alto)}  ${c.pieza.etiqueta}'
            '${c.girada ? ' (girada)' : ''}  en (${cm(c.x)}, ${cm(c.y)})',
          );
        }
      }
      if (plan.noCaben.isNotEmpty) {
        b.writeln('No caben en la hoja (pedir aparte):');
        for (final p in plan.noCaben) {
          b.writeln('  • ${cm(p.anchoCm)} × ${cm(p.altoCm)}  ${p.etiqueta}');
        }
      }
    }
    return b.toString().trim();
  }
}

enum _Orden { area, ladoMayor, perimetro }

enum _Criterio { area, ladoCorto, ladoLargo }

enum _Division { sobranteCorto, sobranteLargo, horizontal, vertical }

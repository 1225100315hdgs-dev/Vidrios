import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Colores de la identidad «Showroom». Es el ÚNICO lugar con colores fijos:
/// todo lo demás los lee de aquí, de [Showroom] o del Theme.
///
/// De día es una sala de exhibición clara y callada; de noche se apaga la
/// sala y se enciende la orilla del vidrio. Los únicos colores vivos son los
/// de los estados.
class AppPalette {
  AppPalette._();

  // Sala de día.
  static const Color paginaDia = Color(0xFFEEF3F1);
  static const Color hojaDia = Color(0xFFFDFEFE);
  static const Color suaveDia = Color(0xFFE6EDEA);
  static const Color marcadoDia = Color(0xFFD6E0DC);
  static const Color lineaDia = Color(0xFFDFE7E4);
  static const Color tintaDia = Color(0xFF0C211B);
  static const Color tenueDia = Color(0xFF566A64);
  static const Color accionDia = Color(0xFF0C2A22);
  static const Color vidrioDia = Color(0xFF168A63);
  static const Color contextoDia = Color(0xFF82968F);
  static const Color fondoAltoDia = Color(0xFFDCE6E2);

  // Sala de noche.
  static const Color paginaNoche = Color(0xFF07090D);
  static const Color hojaNoche = Color(0xFF10151C);
  static const Color suaveNoche = Color(0xFF1B232D);
  static const Color marcadoNoche = Color(0xFF2A3541);
  static const Color lineaNoche = Color(0xFF212A35);
  static const Color tintaNoche = Color(0xFFF2F6FA);
  static const Color tenueNoche = Color(0xFF99A6B4);
  static const Color vidrioNoche = Color(0xFF3DF0AA);
  static const Color contextoNoche = Color(0xFF647383);
  static const Color fondoAltoNoche = Color(0xFF0D131B);

  /// Papel y tinta para lo que se imprime o se firma.
  static const Color blanco = Color(0xFFFFFFFF);

  /// Contraste WCAG entre dos colores (1 a 21).
  static double contraste(Color a, Color b) {
    double canal(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    double brillo(Color c) => 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
    final la = brillo(a), lb = brillo(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// Lo que mejor se lee sobre [fondo]: la tinta o el blanco.
  static Color tintaSobre(Color fondo) => contraste(fondo, tintaDia) >= contraste(fondo, blanco) ? tintaDia : blanco;
}

/// El color del vidrio. El natural es el verde de la orilla del cristal; los
/// demás giran ese mismo tono, así cambian juntos las piezas en 3D, el fondo y
/// los botones, y todo sigue siendo de la misma familia.
enum Tinte {
  cristal('Verde cristal', 0, 1),
  azul('Azul', 58, 1.05),
  rosa('Rosa', 178, 1),
  lavanda('Lavanda', 104, 0.9),
  humo('Humo', 40, 0.14),
  esmeralda('Esmeralda', -10, 1.6),
  ambar('Ámbar', -118, 1.25),
  violeta('Violeta', 116, 1.4),
  dorado('Dorado', -100, 1.2),
  mar('Azul mar', 62, 1.55),
  rubi('Rubí', -166, 1.45),
  medianoche('Medianoche', 82, 1.35),
  turquesa('Turquesa', 26, 1.4);

  const Tinte(this.nombre, this.giro, this.saturacion);

  final String nombre;

  /// Grados que gira el tono y cuánto se aviva.
  final double giro;
  final double saturacion;

  /// Matriz de color para las imágenes (ColorFilter.matrix).
  List<double> get matriz {
    final a = giro * math.pi / 180, c = math.cos(a), s = math.sin(a);
    final h = [
      [0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928],
      [0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283],
      [0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072],
    ];
    final v = saturacion;
    final t = [
      [0.213 + 0.787 * v, 0.715 - 0.715 * v, 0.072 - 0.072 * v],
      [0.213 - 0.213 * v, 0.715 + 0.285 * v, 0.072 - 0.072 * v],
      [0.213 - 0.213 * v, 0.715 - 0.715 * v, 0.072 + 0.928 * v],
    ];
    double m(int f, int k) => t[f][0] * h[0][k] + t[f][1] * h[1][k] + t[f][2] * h[2][k];
    return [
      for (var f = 0; f < 3; f++) ...[m(f, 0), m(f, 1), m(f, 2), 0, 0],
      0, 0, 0, 1, 0, //
    ];
  }

  /// El mismo giro aplicado a un color de la paleta.
  Color aplicar(Color c) {
    if (this == Tinte.cristal) return c;
    final m = matriz;
    double canal(int f) => (m[f * 5] * c.r + m[f * 5 + 1] * c.g + m[f * 5 + 2] * c.b).clamp(0.0, 1.0);
    return Color.from(alpha: c.a, red: canal(0), green: canal(1), blue: canal(2));
  }

  /// Filtro para las imágenes; null en el verde natural.
  ColorFilter? get filtro => this == Tinte.cristal ? null : ColorFilter.matrix(matriz);
}

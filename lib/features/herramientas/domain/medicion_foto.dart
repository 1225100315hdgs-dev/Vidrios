import 'dart:math';

/// Objeto de tamaño conocido que se pone en la foto, pegado a la superficie
/// que se va a medir, para calcular la escala (centímetros por pixel).
class Referencia {
  const Referencia(this.nombre, this.largoCm, this.indicacion);

  final String nombre;
  final double largoCm;

  /// Qué lado marcar en la foto.
  final String indicacion;

  static const tarjeta = Referencia('Tarjeta bancaria o INE', 8.56,
      'Marca las dos esquinas del lado LARGO de la tarjeta.');
  static const hojaCartaLarga = Referencia('Hoja carta (lado largo)', 27.94,
      'Marca las dos esquinas del lado largo de la hoja.');
  static const hojaCartaCorta = Referencia('Hoja carta (lado corto)', 21.59,
      'Marca las dos esquinas del lado corto de la hoja.');
  static const flexometro = Referencia('Flexómetro abierto a 50 cm', 50,
      'Marca el 0 y el 50 del flexómetro.');

  static const comunes = [tarjeta, hojaCartaLarga, hojaCartaCorta, flexometro];

  static Referencia personalizada(double cm) =>
      Referencia('Objeto de $cm cm', cm, 'Marca los dos extremos del objeto.');
}

/// Resultado de una medición.
class Medicion {
  const Medicion({required this.anchoCm, required this.altoCm, required this.margenPct});

  final double anchoCm;
  final double altoCm;

  /// Margen de error aproximado por la precisión de los toques, en %.
  final double margenPct;

  /// "120.5 × 90" (en cm, un decimal solo si hace falta).
  String get texto => '${_fmt(anchoCm)} × ${_fmt(altoCm)}';

  /// Formato para la cotización: "120.5x90".
  String get parametro => '${_fmt(anchoCm)}x${_fmt(altoCm)}';

  static String _fmt(double v) {
    final r = (v * 10).round() / 10;
    return r == r.roundToDouble() ? r.toStringAsFixed(0) : r.toStringAsFixed(1);
  }
}

/// Cálculo puro: con la referencia y dos pares de puntos (ancho y alto)
/// convierte pixeles a centímetros.
class MedicionFoto {
  MedicionFoto._();

  /// Error típico de un toque con el dedo, en pixeles de la imagen mostrada.
  static const errorToquePx = 4.0;

  static double distancia(Point<double> a, Point<double> b) => a.distanceTo(b);

  /// Centímetros por pixel. Null si la referencia es demasiado corta en la
  /// foto (menos de 30 px), porque el error sería enorme.
  static double? escala(Point<double> a, Point<double> b, Referencia ref) {
    final px = distancia(a, b);
    if (px < 30 || ref.largoCm <= 0) return null;
    return ref.largoCm / px;
  }

  static Medicion? medir({
    required Referencia referencia,
    required Point<double> refA,
    required Point<double> refB,
    required Point<double> anchoA,
    required Point<double> anchoB,
    required Point<double> altoA,
    required Point<double> altoB,
  }) {
    final e = escala(refA, refB, referencia);
    if (e == null) return null;
    final refPx = distancia(refA, refB);
    final anchoPx = distancia(anchoA, anchoB);
    final altoPx = distancia(altoA, altoB);
    if (anchoPx < 10 || altoPx < 10) return null;
    // Error relativo: el de la referencia (dos toques) más el de la medida.
    double rel(double px) => 2 * errorToquePx / refPx + 2 * errorToquePx / px;
    final margen = max(rel(anchoPx), rel(altoPx)) * 100;
    return Medicion(
      anchoCm: anchoPx * e,
      altoCm: altoPx * e,
      margenPct: margen,
    );
  }

  /// "120x90,60.5x45x2" → medidas en cm (ancho, alto, piezas) para abrir la
  /// cotización. Las piezas son opcionales (1 si no se indican).
  static List<(double, double, int)> leerParametro(String? texto) {
    if (texto == null || texto.trim().isEmpty) return const [];
    final salida = <(double, double, int)>[];
    for (final parte in texto.split(',')) {
      final m = RegExp(r'^\s*(\d+(?:\.\d+)?)\s*x\s*(\d+(?:\.\d+)?)(?:\s*x\s*(\d{1,3}))?\s*$')
          .firstMatch(parte);
      if (m == null) continue;
      final a = double.parse(m.group(1)!);
      final b = double.parse(m.group(2)!);
      final piezas = int.tryParse(m.group(3) ?? '') ?? 1;
      if (a > 0 && b > 0 && piezas > 0) salida.add((a, b, piezas));
    }
    return salida.take(30).toList();
  }
}

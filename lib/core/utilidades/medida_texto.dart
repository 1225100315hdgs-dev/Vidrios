import 'dinero.dart';

/// Lee una medida escrita como se dice en el taller y la pasa a centímetros.
///
/// Acepta (con punto o coma decimal, con o sin espacio):
///   120 · 120cm · 1.20m · 1,2 m · 1200mm · 48in · 48" · 48 pulg
///   47 1/2"  (pulgadas con fracción) · 3/4in · 1,205mm (la coma de miles)
/// Sin unidad se toma en centímetros. Devuelve null si no se entiende.
class MedidaTexto {
  const MedidaTexto._();

  static const double _cmPorPulgada = 2.54;

  static final _patron = RegExp(
    r'^\s*(\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:[.,]\d+)?)?\s*(?:(\d+)\s*/\s*(\d+))?\s*'
    r'(cm|mm|m|in|pulg(?:adas?)?|"|”|″)?\s*$',
    caseSensitive: false,
  );

  static double? aCm(String texto) {
    final m = _patron.firstMatch(texto.trim());
    if (m == null) return null;
    final entero = m.group(1);
    final num = m.group(2);
    final den = m.group(3);
    if (entero == null && num == null) return null;

    final unidad = (m.group(4) ?? 'cm').toLowerCase();
    // "1,205 mm" son 1205; en metros nadie escribe miles: "1,205 m" es 1.205.
    final numero = unidad == 'm' && entero != null && !entero.contains('.')
        ? entero.replaceAll(',', '.')
        : Numero.sinComas(entero ?? '0');
    var valor = double.tryParse(numero);
    if (valor == null) return null;
    if (num != null) {
      final d = int.parse(den!);
      if (d == 0) return null;
      valor += int.parse(num) / d;
    }
    // Una fracción solo tiene sentido en pulgadas.
    final esPulgada = unidad == 'in' || unidad.startsWith('pulg') || unidad == '"' || unidad == '”' || unidad == '″';
    if (num != null && !esPulgada) return null;

    final cm = switch (unidad) {
      'mm' => valor / 10,
      'm' => valor * 100,
      _ when esPulgada => valor * _cmPorPulgada,
      _ => valor,
    };
    // Décimas de centímetro: lo que se puede medir con flexómetro.
    return (cm * 10).roundToDouble() / 10;
  }

  /// true si el texto trae una unidad distinta de cm (para mostrar la
  /// conversión, p. ej. "48 in = 121.9 cm").
  static bool tieneUnidad(String texto) {
    final m = _patron.firstMatch(texto.trim());
    final u = m?.group(4)?.toLowerCase();
    return u != null && u != 'cm';
  }
}

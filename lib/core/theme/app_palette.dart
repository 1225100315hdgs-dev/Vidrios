import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Colores de la identidad «Fachadas». Es el ÚNICO lugar con colores fijos:
/// todo lo demás los lee de aquí o del Theme.
///
/// La idea: cada cotización es una casa pintada de la calle. Las paredes son
/// colores planos (sin degradados), el texto y los botones son [tinta], y la
/// [luz] amarilla se guarda para una sola cosa: lo que está encendido
/// (aprobado, activo, listo).
class AppPalette {
  AppPalette._();

  /// Obsidiana: texto y botones principales de día.
  static const Color tinta = Color(0xFF1C1024);

  /// Cal: el blanco de las paredes encaladas.
  static const Color cal = Color(0xFFFFFFFF);

  /// Cielo de noche: fondo del modo oscuro.
  static const Color noche = Color(0xFF17091F);

  /// Luz de ventana encendida.
  static const Color luz = Color(0xFFFFD95C);

  /// Sol y luna del cerro.
  static const Color sol = Color(0xFFFF7A3D);
  static const Color luna = Color(0xFFFFF4D6);

  /// Vidrio de una ventana apagada, de día y de noche.
  static const Color vidrioDia = Color(0xFF22324F);
  static const Color vidrioNoche = Color(0xFF1B0B26);

  /// Tonos para dibujar cada tipo de vidrio en el catálogo (son datos del
  /// material, no del tema). Ver FachadaTheme.muestras.
  static const Color vidrioClaro = Color(0xFFCFE6F7);
  static const Color vidrioEspejo = Color(0xFFD5DAE3);
  static const Color vidrioBronce = Color(0xFFB98A57);
  static const Color vidrioHumo = Color(0xFF6A6F7E);
  static const Color vidrioVerde = Color(0xFF84C9A4);
  static const Color vidrioAzul = Color(0xFF6F9BE3);

  /// Contraste WCAG entre dos colores (1 a 21).
  static double contraste(Color a, Color b) {
    double canal(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
    double brillo(Color c) => 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
    final la = brillo(a), lb = brillo(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// La tinta que mejor se lee sobre [fondo]: obsidiana o cal.
  static Color tintaSobre(Color fondo) => contraste(fondo, tinta) >= contraste(fondo, cal) ? tinta : cal;
}

/// Una pintura de casa: el muro y su guardapolvo (la franja de abajo, más
/// oscura, como en las casas del centro). Cada una tiene su versión de día y
/// de noche. El texto encima siempre tiene contraste ≥ 4.5:1.
enum Pintura {
  bugambilia('Bugambilia', Color(0xFFCF1F63), Color(0xFF7A0F3A), Color(0xFFB01454), Color(0xFF5E0A2C)),
  anil('Añil', Color(0xFF2A45C8), Color(0xFF16246F), Color(0xFF2338AE), Color(0xFF121C59)),
  cempasuchil('Cempasúchil', Color(0xFFFFB21A), Color(0xFFB93A1E), Color(0xFFE8980C), Color(0xFF9C2D15)),
  nopal('Nopal', Color(0xFF1F7A4D), Color(0xFF0C4229), Color(0xFF17653E), Color(0xFF083420)),
  cantera('Cantera', Color(0xFFF7B9A6), Color(0xFF8E1D4C), Color(0xFFE09A85), Color(0xFF741640)),
  oxido('Óxido', Color(0xFFC2401F), Color(0xFF72200C), Color(0xFFA3321A), Color(0xFF591809)),
  jacaranda('Jacaranda', Color(0xFF6D4BC9), Color(0xFF3A2580), Color(0xFF5A3CB0), Color(0xFF2D1C69)),
  agua('Agua', Color(0xFFA5E0C6), Color(0xFF1F7A4D), Color(0xFF63B595), Color(0xFF17653E)),
  cielo('Cielo', Color(0xFFB4D0FA), Color(0xFF2A45C8), Color(0xFF86AAE8), Color(0xFF2338AE)),
  granada('Granada', Color(0xFFA8142C), Color(0xFF5C0918), Color(0xFF8F1125), Color(0xFF470712)),
  turquesa('Turquesa', Color(0xFF0B7A80), Color(0xFF064549), Color(0xFF09656A), Color(0xFF053639)),
  lavanda('Lavanda', Color(0xFFCDBBF7), Color(0xFF5A3CB0), Color(0xFFA791E3), Color(0xFF4A3095)),
  medianoche('Medianoche', Color(0xFF332A8C), Color(0xFF1A1552), Color(0xFF3D34A0), Color(0xFF1A1552)),
  obsidiana('Obsidiana', Color(0xFF453A50), Color(0xFF231A2C), Color(0xFF54475F), Color(0xFF2B2035));

  const Pintura(this.nombre, this._muroDia, this._zocloDia, this._muroNoche, this._zocloNoche);

  final String nombre;
  final Color _muroDia;
  final Color _zocloDia;
  final Color _muroNoche;
  final Color _zocloNoche;

  /// Color de la pared.
  Color muro(Brightness b) => b == Brightness.dark ? _muroNoche : _muroDia;

  /// Guardapolvo: la franja de abajo.
  Color zoclo(Brightness b) => b == Brightness.dark ? _zocloNoche : _zocloDia;

  /// Texto e íconos sobre el muro y sobre el guardapolvo.
  Color tinta(Brightness b) => AppPalette.tintaSobre(muro(b));
  Color tintaZoclo(Brightness b) => AppPalette.tintaSobre(zoclo(b));

  /// Las pinturas de la calle: con ellas se reparten clientes, íconos y
  /// mosaicos. El orden importa: dos vecinas no se parecen.
  static const calle = [bugambilia, cielo, cempasuchil, anil, agua, oxido, cantera, nopal, jacaranda];

  /// Pintura estable para un texto o un ícono (siempre le toca la misma).
  static Pintura para(Object clave) {
    final n = switch (clave) {
      final IconData i => i.codePoint,
      final String s => s.trim().toLowerCase().codeUnits.fold(7, (a, b) => (a * 31 + b) & 0x7fffffff),
      final int i => i.abs(),
      _ => clave.hashCode,
    };
    return calle[n % calle.length];
  }
}

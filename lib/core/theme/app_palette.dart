import 'package:material_ui/material_ui.dart';

/// Colores de marca. Es el ÚNICO lugar con colores fijos: todo lo demás se
/// deriva de aquí con ColorScheme.fromSeed y se lee desde el Theme.
class AppPalette {
  AppPalette._();

  /// Azul cristal: semilla del esquema y color de los degradados.
  static const Color azulCristal = Color(0xFF4FC3F7);

  /// Turquesa: acento (tertiary del esquema).
  static const Color turquesa = Color(0xFF26C6DA);

  /// Ámbar: botones de acción principal (texto oscuro encima, contraste
  /// mayor a 10:1). Ver CristalTheme.accion.
  static const Color ambar = Color(0xFFFFB300);
  static const Color ambarProfundo = Color(0xFFFF8F00);
  static const Color sobreAmbar = Color(0xFF2B1D00);

  /// Tonos para dibujar cada tipo de vidrio en el catálogo (son datos del
  /// material, no del tema). Ver CristalTheme.muestras.
  static const Color vidrioClaro = Color(0xFFBEE7FA);
  static const Color vidrioEspejo = Color(0xFFC9D2DC);
  static const Color vidrioBronce = Color(0xFFB58B5E);
  static const Color vidrioHumo = Color(0xFF6B7785);
  static const Color vidrioVerde = Color(0xFF7FC8A9);
  static const Color vidrioAzul = Color(0xFF6FA8DC);

  /// Estados semánticos (se ajustan por brillo en CristalTheme).
  static const Color exito = Color(0xFF16A34A);
  static const Color advertencia = Color(0xFFF59E0B);
  static const Color peligro = Color(0xFFDC2626);
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Hora, batería y botones del teléfono: siempre se leen sobre [fondo], sea
/// el cielo claro, la noche, una pared de color o la barra de tinta.
class BarrasSistema extends StatelessWidget {
  const BarrasSistema({super.key, required this.fondo, required this.child});

  final Color fondo;
  final Widget child;

  /// Íconos claros sobre fondos oscuros y al revés.
  static SystemUiOverlayStyle sobre(Color fondo) {
    final oscuro = ThemeData.estimateBrightnessForColor(fondo) == Brightness.dark;
    final iconos = oscuro ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: const Color(0x00000000),
      statusBarIconBrightness: iconos,
      // En iOS se indica el fondo, no los íconos.
      statusBarBrightness: oscuro ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: fondo,
      systemNavigationBarIconBrightness: iconos,
    );
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(value: sobre(fondo), child: child);
}

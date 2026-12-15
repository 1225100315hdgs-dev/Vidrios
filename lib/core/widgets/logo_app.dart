import 'package:material_ui/material_ui.dart';

import '../theme/cristal_theme.dart';

/// Logotipo: el motivo del ícono (assets/icon/icon_foreground.png) sobre el
/// degradado de marca. Si el archivo no existe, muestra un ícono de ventana.
class LogoApp extends StatelessWidget {
  const LogoApp({super.key, this.tamano = 120});

  final double tamano;

  static const String rutaPrimerPlano = 'assets/icon/icon_foreground.png';

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Logotipo de Vidrio Presupuestos',
      image: true,
      child: Container(
        width: tamano,
        height: tamano,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: k.encabezado,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(tamano * 0.26),
          boxShadow: k.sombra,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          rutaPrimerPlano,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (context, error, stack) =>
              Icon(Icons.window_rounded, size: tamano * 0.6, color: c.onPrimary),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/fachada_theme.dart';
import 'animaciones.dart';

/// Bloque plano de color: la caja básica de la app. Sin borde, sin sombra y
/// sin degradado; se distingue del fondo solo por su tono.
///
/// Con [pintura] se vuelve una pared: toma el color de la casa y todo lo que
/// va adentro (textos, íconos, botones) cambia de tinta para leerse bien.
class Bloque extends StatelessWidget {
  const Bloque({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radio = 26,
    this.onTap,
    this.color,
    this.pintura,
    this.margen = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;
  final VoidCallback? onTap;

  /// Color de la caja; si no se da, el del tema.
  final Color? color;

  /// Pinta el bloque como la pared de una casa.
  final Pintura? pintura;
  final EdgeInsetsGeometry margen;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final borde = BorderRadius.circular(radio);
    final fondo = pintura?.muro(Theme.of(context).brightness) ?? color ?? k.bloque;
    Widget contenido = Padding(padding: padding, child: child);
    if (pintura != null) contenido = SobreMuro(fondo: fondo, child: contenido);
    // Material: las filas (ListTile) e InkWell de adentro pintan su
    // resaltado encima del color y no debajo.
    contenido = Material(
      color: fondo,
      borderRadius: borde,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? contenido : InkWell(onTap: onTap, child: contenido),
    );
    if (onTap != null) contenido = PressableScale(onTap: onTap, child: contenido);
    return Padding(padding: margen, child: contenido);
  }
}

/// Ajusta el tema de [child] para que se lea encima de una pared de color:
/// textos e íconos toman la tinta que más contrasta con [fondo] y las cajas
/// de adentro se vuelven un tono de la misma pared.
class SobreMuro extends StatelessWidget {
  const SobreMuro({super.key, required this.fondo, required this.child});

  final Color fondo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tinta = AppPalette.tintaSobre(fondo);
    Color tono(double t) => Color.lerp(fondo, tinta, t)!;
    // Texto secundario: un poco más suave, pero nunca por debajo de 4.5:1.
    var suave = tono(0.82);
    if (AppPalette.contraste(suave, fondo) < 4.5) suave = tinta;
    final c = tema.colorScheme.copyWith(
      surface: fondo,
      onSurface: tinta,
      onSurfaceVariant: suave,
      surfaceContainerLow: tono(0.06),
      surfaceContainer: tono(0.10),
      surfaceContainerHigh: tono(0.16),
      surfaceContainerHighest: tono(0.22),
      outline: tono(0.55),
      outlineVariant: tono(0.24),
      primary: tinta,
      onPrimary: fondo,
    );
    return Theme(
      data: tema.copyWith(
        colorScheme: c,
        iconTheme: IconThemeData(color: tinta),
        dividerTheme: DividerThemeData(color: tono(0.24), space: 1, thickness: 1.2),
        textTheme: tema.textTheme.apply(bodyColor: tinta, displayColor: tinta),
        listTileTheme: tema.listTileTheme.copyWith(
          iconColor: tinta,
          titleTextStyle: tema.listTileTheme.titleTextStyle?.copyWith(color: tinta),
          subtitleTextStyle: tema.listTileTheme.subtitleTextStyle?.copyWith(color: suave),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: tinta)
              .merge(tema.textButtonTheme.style?.copyWith(foregroundColor: WidgetStatePropertyAll(tinta))),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: tema.filledButtonTheme.style?.copyWith(
            backgroundColor: WidgetStatePropertyAll(tinta),
            foregroundColor: WidgetStatePropertyAll(AppPalette.tintaSobre(tinta)),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: tema.outlinedButtonTheme.style?.copyWith(
            backgroundColor: WidgetStatePropertyAll(tono(0.16)),
            foregroundColor: WidgetStatePropertyAll(tinta),
          ),
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: tinta),
        child: IconTheme.merge(
          data: IconThemeData(color: tinta),
          child: child,
        ),
      ),
    );
  }
}

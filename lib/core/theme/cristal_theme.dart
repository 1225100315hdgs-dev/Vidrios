import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

/// Par de colores fondo/contenido con contraste suficiente.
@immutable
class Tono {
  const Tono(this.fondo, this.contenido);
  final Color fondo;
  final Color contenido;

  static Tono lerp(Tono a, Tono b, double t) =>
      Tono(Color.lerp(a.fondo, b.fondo, t)!, Color.lerp(a.contenido, b.contenido, t)!);
}

/// Extensión del tema con todo lo "de cristal": degradados, vidrio
/// translúcido, desenfoque, sombras y tonos de estado. Los widgets la leen
/// con `CristalTheme.of(context)`; así funcionan igual en claro y oscuro.
@immutable
class CristalTheme extends ThemeExtension<CristalTheme> {
  const CristalTheme({
    required this.fondo,
    required this.manchas,
    required this.encabezado,
    required this.vidrio,
    required this.bordeVidrio,
    required this.brillo,
    required this.desenfoque,
    required this.sombra,
    required this.exito,
    required this.advertencia,
    required this.peligro,
    required this.info,
    required this.neutro,
    required this.muestras,
    required this.accion,
    required this.sobreAccion,
  });

  /// Degradado de fondo de las pantallas principales.
  final List<Color> fondo;

  /// Manchas de color difuminadas detrás del vidrio.
  final List<Color> manchas;

  /// Degradado de encabezados y tarjeta principal.
  final List<Color> encabezado;

  /// Relleno translúcido de las tarjetas de vidrio.
  final Color vidrio;

  /// Borde fino semitransparente del vidrio.
  final Color bordeVidrio;

  /// Reflejo diagonal sutil sobre el vidrio.
  final Color brillo;

  /// Sigma del BackdropFilter.
  final double desenfoque;

  final List<BoxShadow> sombra;
  final Tono exito;
  final Tono advertencia;
  final Tono peligro;
  final Tono info;
  final Tono neutro;

  /// Color base para dibujar cada tipo de vidrio del catálogo.
  final Map<String, Color> muestras;

  /// Degradado ámbar de los botones de acción principal.
  final List<Color> accion;

  /// Texto e íconos sobre [accion].
  final Color sobreAccion;

  static CristalTheme of(BuildContext context) =>
      Theme.of(context).extension<CristalTheme>()!;

  /// Construye la extensión a partir del esquema de color.
  factory CristalTheme.desde(ColorScheme c) {
    final oscuro = c.brightness == Brightness.dark;
    Tono tono(Color base) => Tono(
          base.withValues(alpha: oscuro ? 0.22 : 0.14),
          Color.lerp(base, oscuro ? Colors.white : Colors.black, oscuro ? 0.45 : 0.5)!,
        );
    return CristalTheme(
      fondo: oscuro
          ? [c.surfaceContainerLowest, c.surface, c.surfaceContainerLow]
          : [
              Color.lerp(c.surface, AppPalette.azulCristal, 0.10)!,
              c.surface,
              Color.lerp(c.surface, AppPalette.turquesa, 0.08)!,
            ],
      manchas: [
        AppPalette.azulCristal.withValues(alpha: oscuro ? 0.30 : 0.35),
        AppPalette.turquesa.withValues(alpha: oscuro ? 0.22 : 0.28),
        c.primary.withValues(alpha: oscuro ? 0.18 : 0.16),
      ],
      // Ambos extremos tienen contraste ≥ 4.5:1 con onPrimary (claro) o con
      // onSurface (oscuro), así el texto sobre el degradado se lee bien.
      encabezado: oscuro
          ? [c.primaryContainer, c.tertiaryContainer]
          : [c.primary, c.tertiary],
      vidrio: oscuro
          ? c.surfaceContainerHigh.withValues(alpha: 0.55)
          : c.surfaceContainerLowest.withValues(alpha: 0.62),
      bordeVidrio: oscuro
          ? c.onSurface.withValues(alpha: 0.14)
          : c.surfaceContainerLowest.withValues(alpha: 0.85),
      brillo: c.surfaceContainerLowest.withValues(alpha: oscuro ? 0.06 : 0.35),
      desenfoque: 18,
      sombra: [
        BoxShadow(
          color: c.shadow.withValues(alpha: oscuro ? 0.35 : 0.08),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ],
      exito: tono(AppPalette.exito),
      advertencia: tono(AppPalette.advertencia),
      peligro: tono(AppPalette.peligro),
      info: tono(AppPalette.azulCristal),
      neutro: Tono(c.surfaceContainerHighest, c.onSurfaceVariant),
      muestras: const {
        'claro': AppPalette.vidrioClaro,
        'espejo': AppPalette.vidrioEspejo,
        'bronce': AppPalette.vidrioBronce,
        'humo': AppPalette.vidrioHumo,
        'verde': AppPalette.vidrioVerde,
        'azul': AppPalette.vidrioAzul,
      },
      accion: const [AppPalette.ambar, AppPalette.ambarProfundo],
      sobreAccion: AppPalette.sobreAmbar,
    );
  }

  @override
  CristalTheme copyWith({double? desenfoque}) => CristalTheme(
        fondo: fondo,
        manchas: manchas,
        encabezado: encabezado,
        vidrio: vidrio,
        bordeVidrio: bordeVidrio,
        brillo: brillo,
        desenfoque: desenfoque ?? this.desenfoque,
        sombra: sombra,
        exito: exito,
        advertencia: advertencia,
        peligro: peligro,
        info: info,
        neutro: neutro,
        muestras: muestras,
        accion: accion,
        sobreAccion: sobreAccion,
      );

  /// Interpola para que AnimatedTheme cambie suave entre claro y oscuro.
  @override
  CristalTheme lerp(ThemeExtension<CristalTheme>? other, double t) {
    if (other is! CristalTheme) return this;
    List<Color> l(List<Color> a, List<Color> b) =>
        [for (var i = 0; i < a.length && i < b.length; i++) Color.lerp(a[i], b[i], t)!];
    return CristalTheme(
      fondo: l(fondo, other.fondo),
      manchas: l(manchas, other.manchas),
      encabezado: l(encabezado, other.encabezado),
      vidrio: Color.lerp(vidrio, other.vidrio, t)!,
      bordeVidrio: Color.lerp(bordeVidrio, other.bordeVidrio, t)!,
      brillo: Color.lerp(brillo, other.brillo, t)!,
      desenfoque: lerpDouble(desenfoque, other.desenfoque, t)!,
      sombra: BoxShadow.lerpList(sombra, other.sombra, t)!,
      exito: Tono.lerp(exito, other.exito, t),
      advertencia: Tono.lerp(advertencia, other.advertencia, t),
      peligro: Tono.lerp(peligro, other.peligro, t),
      info: Tono.lerp(info, other.info, t),
      neutro: Tono.lerp(neutro, other.neutro, t),
      muestras: t < 0.5 ? muestras : other.muestras,
      accion: l(accion, other.accion),
      sobreAccion: Color.lerp(sobreAccion, other.sobreAccion, t)!,
    );
  }
}

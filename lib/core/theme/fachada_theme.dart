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

/// Tokens de la identidad «Fachadas»: paredes planas, tinta, luz y cielo.
/// Los widgets la leen con `FachadaTheme.of(context)`; así funcionan igual de
/// día (claro) y de noche (oscuro).
@immutable
class FachadaTheme extends ThemeExtension<FachadaTheme> {
  const FachadaTheme({
    required this.pintura,
    required this.muro,
    required this.sobreMuro,
    required this.zoclo,
    required this.sobreZoclo,
    required this.cielo,
    required this.sobreCielo,
    required this.astro,
    required this.tinta,
    required this.sobreTinta,
    required this.luz,
    required this.sobreLuz,
    required this.vidrioApagado,
    required this.bloque,
    required this.bloqueFuerte,
    required this.linea,
    required this.barra,
    required this.sobreBarra,
    required this.sombra,
    required this.exito,
    required this.advertencia,
    required this.peligro,
    required this.info,
    required this.neutro,
    required this.muestras,
  });

  /// Pintura elegida en Ajustes › Apariencia.
  final Pintura pintura;

  /// Pared de la pintura elegida y su guardapolvo, con su texto encima.
  final Color muro;
  final Color sobreMuro;
  final Color zoclo;
  final Color sobreZoclo;

  /// Cielo del cerro (Inicio, acceso, metas) y el texto encima.
  final Color cielo;
  final Color sobreCielo;

  /// Sol de día, luna de noche.
  final Color astro;

  /// Obsidiana de día, cal de noche: botón principal y marcos.
  final Color tinta;
  final Color sobreTinta;

  /// Ventana encendida. Solo para lo que está activo, aprobado o listo.
  final Color luz;
  final Color sobreLuz;

  /// Ventana sin luz.
  final Color vidrioApagado;

  /// Relleno de los bloques y uno más marcado (campos, chips).
  final Color bloque;
  final Color bloqueFuerte;

  /// Línea fina que separa filas.
  final Color linea;

  /// Barra de navegación.
  final Color barra;
  final Color sobreBarra;

  /// Sombra solo para lo que de verdad flota (botón, burbuja, menús).
  final List<BoxShadow> sombra;

  final Tono exito;
  final Tono advertencia;
  final Tono peligro;
  final Tono info;
  final Tono neutro;

  /// Color base para dibujar cada tipo de vidrio del catálogo.
  final Map<String, Color> muestras;

  /// Color de la serie principal en las gráficas: la pared si se distingue de
  /// la página; con una pintura clara, el color principal del tema.
  static Color serie(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final muro = of(context).muro;
    return AppPalette.contraste(muro, c.surface) >= 3 ? muro : c.primary;
  }

  /// Color de lo que acompaña a la serie principal (3:1 con la página).
  static Color serieSuave(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? const Color(0xFF7A5B8D) : const Color(0xFF9C8CA8);

  static FachadaTheme of(BuildContext context) => Theme.of(context).extension<FachadaTheme>()!;

  /// Construye los tokens a partir del esquema de color y la pintura.
  factory FachadaTheme.desde(ColorScheme c, [Pintura pintura = Pintura.bugambilia]) {
    final b = c.brightness;
    final oscuro = b == Brightness.dark;
    final cielo = oscuro
        ? Color.lerp(pintura.zoclo(b), const Color(0xFF220E3C), 0.72)!
        : Color.lerp(pintura.muro(b), AppPalette.cal, 0.80)!;
    return FachadaTheme(
      pintura: pintura,
      muro: pintura.muro(b),
      sobreMuro: pintura.tinta(b),
      zoclo: pintura.zoclo(b),
      sobreZoclo: pintura.tintaZoclo(b),
      cielo: cielo,
      sobreCielo: oscuro ? AppPalette.cal : AppPalette.tinta,
      astro: oscuro ? AppPalette.luna : AppPalette.sol,
      tinta: oscuro ? AppPalette.cal : AppPalette.tinta,
      sobreTinta: oscuro ? AppPalette.tinta : AppPalette.cal,
      luz: AppPalette.luz,
      sobreLuz: AppPalette.tinta,
      vidrioApagado: oscuro ? AppPalette.vidrioNoche : AppPalette.vidrioDia,
      bloque: c.surfaceContainer,
      bloqueFuerte: c.surfaceContainerHigh,
      linea: c.outlineVariant,
      barra: oscuro ? c.surfaceContainerHigh : AppPalette.tinta,
      sobreBarra: AppPalette.cal,
      sombra: [
        BoxShadow(
          color: AppPalette.tinta.withValues(alpha: oscuro ? 0.55 : 0.22),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ],
      exito: oscuro
          ? const Tono(Color(0xFF123D2A), Color(0xFF8FE3B8))
          : const Tono(Color(0xFFD5F0E1), Color(0xFF0F5A35)),
      advertencia: oscuro
          ? const Tono(Color(0xFF4A3205), Color(0xFFFFD98A))
          : const Tono(Color(0xFFFFE7B0), Color(0xFF6B3E00)),
      peligro: oscuro
          ? const Tono(Color(0xFF551712), Color(0xFFFFB4A8))
          : const Tono(Color(0xFFFFD9D3), Color(0xFF9B1B12)),
      info: oscuro
          ? const Tono(Color(0xFF1F2C6B), Color(0xFFB9C8FF))
          : const Tono(Color(0xFFDCE5FF), Color(0xFF22389F)),
      neutro: Tono(c.surfaceContainerHigh, c.onSurfaceVariant),
      muestras: const {
        'claro': AppPalette.vidrioClaro,
        'espejo': AppPalette.vidrioEspejo,
        'bronce': AppPalette.vidrioBronce,
        'humo': AppPalette.vidrioHumo,
        'verde': AppPalette.vidrioVerde,
        'azul': AppPalette.vidrioAzul,
      },
    );
  }

  @override
  FachadaTheme copyWith({Pintura? pintura}) => this;

  /// Interpola para que AnimatedTheme pase suave del día a la noche.
  @override
  FachadaTheme lerp(ThemeExtension<FachadaTheme>? other, double t) {
    if (other is! FachadaTheme) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return FachadaTheme(
      pintura: t < 0.5 ? pintura : other.pintura,
      muro: l(muro, other.muro),
      sobreMuro: l(sobreMuro, other.sobreMuro),
      zoclo: l(zoclo, other.zoclo),
      sobreZoclo: l(sobreZoclo, other.sobreZoclo),
      cielo: l(cielo, other.cielo),
      sobreCielo: l(sobreCielo, other.sobreCielo),
      astro: l(astro, other.astro),
      tinta: l(tinta, other.tinta),
      sobreTinta: l(sobreTinta, other.sobreTinta),
      luz: l(luz, other.luz),
      sobreLuz: l(sobreLuz, other.sobreLuz),
      vidrioApagado: l(vidrioApagado, other.vidrioApagado),
      bloque: l(bloque, other.bloque),
      bloqueFuerte: l(bloqueFuerte, other.bloqueFuerte),
      linea: l(linea, other.linea),
      barra: l(barra, other.barra),
      sobreBarra: l(sobreBarra, other.sobreBarra),
      sombra: BoxShadow.lerpList(sombra, other.sombra, t)!,
      exito: Tono.lerp(exito, other.exito, t),
      advertencia: Tono.lerp(advertencia, other.advertencia, t),
      peligro: Tono.lerp(peligro, other.peligro, t),
      info: Tono.lerp(info, other.info, t),
      neutro: Tono.lerp(neutro, other.neutro, t),
      muestras: t < 0.5 ? muestras : other.muestras,
    );
  }
}

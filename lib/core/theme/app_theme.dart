import 'dart:ui' show FontFeature;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'acentos.dart';
import 'app_palette.dart';
import 'cristal_theme.dart';
import '../widgets/prisma.dart';

/// Tema de la app: Material 3, esquema generado desde el azul cristal y
/// acento turquesa, tipografía Poppins y extensión CristalTheme.
class AppTheme {
  AppTheme._();

  /// Altura mínima de botones y campos táctiles (accesibilidad: ≥ 48 dp).
  static const double alturaMinimaTactil = 48;

  /// Radios estándar.
  static const double radioChico = 12;
  static const double radio = 16;
  static const double radioGrande = 24;

  static ColorScheme esquema(Brightness brillo, [Acento acento = Acento.cristal]) {
    final base = ColorScheme.fromSeed(seedColor: acento.semilla, brightness: brillo);
    // El acento entra como "tertiary" tomando los tonos accesibles de su
    // propio esquema (fondo y texto con contraste ≥ 4.5:1).
    final segundo = ColorScheme.fromSeed(seedColor: acento.secundario, brightness: brillo);
    final esquema = base.copyWith(
      tertiary: segundo.primary,
      onTertiary: segundo.onPrimary,
      tertiaryContainer: segundo.primaryContainer,
      onTertiaryContainer: segundo.onPrimaryContainer,
    );
    if (brillo == Brightness.light) return esquema;
    // "Cristal nocturno": fondo azul noche y acentos vivos. El texto oscuro
    // sobre los colores vivos tiene contraste mayor a 7:1.
    return esquema.copyWith(
      primary: acento.brillante,
      onPrimary: const Color(0xFF06202F),
      tertiary: acento.brillanteSecundario,
      onTertiary: const Color(0xFF06202F),
      surface: const Color(0xFF0B1826),
      surfaceDim: const Color(0xFF08131F),
      surfaceBright: const Color(0xFF1B2F44),
      surfaceContainerLowest: const Color(0xFF07111C),
      surfaceContainerLow: const Color(0xFF0E1D2D),
      surfaceContainer: const Color(0xFF122436),
      surfaceContainerHigh: const Color(0xFF172B40),
      surfaceContainerHighest: const Color(0xFF1D344C),
      onSurface: const Color(0xFFE8F1F8),
      onSurfaceVariant: const Color(0xFF9FB6CA),
      outline: const Color(0xFF5D7690),
      outlineVariant: const Color(0xFF2A4258),
    );
  }

  static ThemeData get lightTheme => _construir(esquema(Brightness.light));
  static ThemeData get darkTheme => _construir(esquema(Brightness.dark));

  /// Tema con el color y el accesorio de Vidrín ganados como premio.
  static ThemeData tema(
    Brightness brillo, {
    Acento acento = Acento.cristal,
    AccesorioVidrin accesorio = AccesorioVidrin.ninguno,
  }) => _construir(esquema(brillo, acento), accesorio);

  /// Familia Poppins: si los .ttf están en assets/google_fonts/ se usan sin
  /// internet; si no, google_fonts los descarga una vez y los guarda.
  /// Las pruebas lo apagan (test/flutter_test_config.dart) porque ahí no hay
  /// red ni fuentes.
  static bool usarPoppins = true;
  static String? get _familia => usarPoppins ? GoogleFonts.poppins().fontFamily : null;

  static ThemeData _construir(ColorScheme c, [AccesorioVidrin accesorio = AccesorioVidrin.ninguno]) {
    final cristal = CristalTheme.desde(c);
    final oscuro = c.brightness == Brightness.dark;
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio));
    // Campos llenos con borde muy suave (más moderno que el contorno marcado).
    final bordeCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radio),
      borderSide: BorderSide(color: c.outlineVariant.withValues(alpha: 0.45)),
    );
    const tamanoMinimo = Size(64, alturaMinimaTactil);

    // Las cifras grandes usan números tabulares: los importes quedan
    // alineados y no "bailan" al cambiar.
    TextStyle t(double tam, FontWeight peso, {double? alto, double? letras, bool cifras = false}) => TextStyle(
      fontSize: tam,
      fontWeight: peso,
      height: alto,
      letterSpacing: letras,
      fontFeatures: cifras ? const [FontFeature.tabularFigures()] : null,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: c,
      fontFamily: _familia,
      extensions: [
        cristal,
        PersonalizacionTema(accesorio: accesorio),
      ],
      scaffoldBackgroundColor: oscuro ? c.surface : c.surfaceContainerLow,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      textTheme: TextTheme(
        displaySmall: t(32, FontWeight.w800, letras: -0.6, cifras: true),
        headlineLarge: t(28, FontWeight.w800, letras: -0.5, cifras: true),
        headlineMedium: t(24, FontWeight.w800, letras: -0.4, cifras: true),
        headlineSmall: t(21, FontWeight.w700, letras: -0.2, cifras: true),
        titleLarge: t(19, FontWeight.w700, letras: -0.1),
        titleMedium: t(15.5, FontWeight.w600),
        titleSmall: t(14, FontWeight.w600),
        bodyLarge: t(15.5, FontWeight.w400, alto: 1.45),
        bodyMedium: t(14, FontWeight.w400, alto: 1.4),
        bodySmall: t(12, FontWeight.w400, alto: 1.4),
        labelLarge: t(14, FontWeight.w600),
        labelMedium: t(12, FontWeight.w600),
        labelSmall: t(11, FontWeight.w600, letras: 0.3),
      ).apply(bodyColor: c.onSurface, displayColor: c.onSurface),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface.withValues(alpha: 0),
        surfaceTintColor: c.surface.withValues(alpha: 0),
        foregroundColor: c.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        titleSpacing: 16,
        titleTextStyle: TextStyle(
          fontFamily: _familia,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: c.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radio),
          side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: oscuro ? c.surfaceContainerHigh.withValues(alpha: 0.7) : c.surfaceContainerLowest,
        border: bordeCampo,
        enabledBorder: bordeCampo,
        focusedBorder: bordeCampo.copyWith(borderSide: BorderSide(color: c.primary, width: 2)),
        errorBorder: bordeCampo.copyWith(borderSide: BorderSide(color: c.error)),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        prefixIconColor: c.onSurfaceVariant,
      ),
      // Botones: esquinas de 16 px, texto seminegrita, íconos de 20 px y una
      // sombra de color que aparece al pasar o enfocar (no al estar quieto).
      filledButtonTheme: FilledButtonThemeData(
        style:
            FilledButton.styleFrom(
              minimumSize: tamanoMinimo,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: forma,
              iconSize: 20,
              shadowColor: c.primary.withValues(alpha: 0.45),
              textStyle: TextStyle(fontFamily: _familia, fontSize: 15, fontWeight: FontWeight.w600),
            ).copyWith(
              elevation: WidgetStateProperty.resolveWith(
                (s) => s.contains(WidgetState.disabled) || s.contains(WidgetState.pressed)
                    ? 0
                    : (s.contains(WidgetState.hovered) || s.contains(WidgetState.focused) ? 4 : 1),
              ),
            ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: tamanoMinimo,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: forma,
          iconSize: 20,
          foregroundColor: c.primary,
          backgroundColor: cristal.vidrio,
          side: BorderSide(color: c.primary.withValues(alpha: 0.35)),
          textStyle: TextStyle(fontFamily: _familia, fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: c.primary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioChico)),
          textStyle: TextStyle(fontFamily: _familia, fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48), highlightColor: c.primary.withValues(alpha: 0.12)),
      ),
      // Los FAB principales usan BotonFlotante (degradado); este tema queda
      // para cualquier FloatingActionButton estándar.
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 3,
        highlightElevation: 1,
        shape: const StadiumBorder(),
        extendedTextStyle: TextStyle(fontFamily: _familia, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        elevation: 0,
        backgroundColor: cristal.vidrio,
        surfaceTintColor: c.surface.withValues(alpha: 0),
        shadowColor: c.surface.withValues(alpha: 0),
        indicatorColor: c.primaryContainer,
        indicatorShape: const StadiumBorder(),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 22,
            color: s.contains(WidgetState.selected) ? c.onPrimaryContainer : c.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => TextStyle(
            fontFamily: _familia,
            fontSize: 11,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? c.onSurface : c.onSurfaceVariant,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: cristal.vidrio,
        indicatorColor: c.primaryContainer,
        labelType: NavigationRailLabelType.all,
      ),
      // Avisos flotantes con margen, sombra y texto seminegrita.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: forma,
        elevation: 6,
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        contentTextStyle: TextStyle(fontFamily: _familia, fontWeight: FontWeight.w600, color: c.onInverseSurface),
        actionTextColor: c.inversePrimary,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.primary,
        shape: forma,
        minVerticalPadding: 8,
        horizontalTitleGap: 12,
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.6)),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        backgroundColor: cristal.vidrio,
        selectedColor: c.primaryContainer,
        labelStyle: TextStyle(fontFamily: _familia, color: c.onSurface, fontWeight: FontWeight.w500),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 48),
          selectedBackgroundColor: c.primaryContainer,
          selectedForegroundColor: c.onPrimaryContainer,
          side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.6)),
          shape: const StadiumBorder(),
        ),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: TextStyle(
          fontFamily: _familia,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: c.onSurface,
        ),
        backgroundColor: oscuro ? c.surfaceContainerHigh : c.surfaceContainerLowest,
        surfaceTintColor: c.surface.withValues(alpha: 0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radioGrande),
          side: BorderSide(color: cristal.bordeVidrio),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: oscuro ? c.surfaceContainerHigh : c.surfaceContainerLowest,
        surfaceTintColor: c.surface.withValues(alpha: 0),
        elevation: 6,
        shadowColor: c.shadow.withValues(alpha: 0.25),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radio),
          side: BorderSide(color: c.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.inverseSurface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(10),
        ),
        textStyle: TextStyle(fontFamily: _familia, color: c.onInverseSurface, fontSize: 12),
      ),
      // Interruptores y casillas con el turquesa de marca.
      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? const Icon(Icons.check_rounded, size: 16) : null,
        ),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.tertiary : null),
      ),
      checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6))),
      badgeTheme: BadgeThemeData(backgroundColor: AppPalette.ambarProfundo, textColor: AppPalette.sobreAmbar),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surfaceContainerLow,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radioGrande))),
      ),
      dividerTheme: DividerThemeData(color: c.outlineVariant, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.primary, linearTrackColor: c.surfaceContainerHighest),
      tabBarTheme: TabBarThemeData(
        dividerColor: c.outlineVariant.withValues(alpha: 0),
        indicatorSize: TabBarIndicatorSize.tab,
        // Pestaña elegida con la luz del prisma.
        indicator: BoxDecoration(
          gradient: degradadoPrisma(opacidad: oscuro ? 0.32 : 0.22),
          borderRadius: BorderRadius.circular(radioChico),
        ),
        labelColor: c.onSurface,
        unselectedLabelColor: c.onSurfaceVariant,
        labelStyle: TextStyle(fontFamily: _familia, fontWeight: FontWeight.w600),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import 'acentos.dart';
import 'app_palette.dart';
import 'fachada_theme.dart';

/// Tema «Fachadas»: paredes planas de color, tinta obsidiana, cal y una sola
/// luz amarilla. Sin degradados, sin desenfoques y sin bordes: lo que separa
/// las cosas es el color y el tamaño de la letra.
///
/// Letras (incluidas en la app, no se descargan):
/// - Big Shoulders para títulos y cifras: alta y de trazos rectos, como el
///   rótulo pintado en la barda de una vidriería.
/// - Onest para leer: medidas, nombres y botones.
class AppTheme {
  AppTheme._();

  static const String letraTitulo = 'BigShoulders';
  static const String letraTexto = 'Onest';

  /// Altura mínima de botones y campos táctiles (accesibilidad: ≥ 48 dp).
  static const double alturaMinimaTactil = 48;

  /// Radios: chico para piezas pequeñas, medio para campos y filas, grande
  /// para paredes y hojas.
  static const double radioChico = 12;
  static const double radio = 18;
  static const double radioGrande = 32;

  static ColorScheme esquema(Brightness brillo, [Acento acento = Acento.cristal]) {
    final p = acento.pintura;
    if (brillo == Brightness.dark) {
      // De noche la pintura se aclara hasta leerse bien sobre el cielo.
      final claro = _hasta(p.muro(brillo), AppPalette.cal, AppPalette.noche, 7);
      final caja = Color.lerp(p.muro(brillo), AppPalette.noche, 0.35)!;
      return ColorScheme(
        brightness: brillo,
        primary: claro,
        onPrimary: AppPalette.tinta,
        primaryContainer: caja,
        onPrimaryContainer: _hasta(caja, AppPalette.cal, caja, 7),
        secondary: const Color(0xFFD9C9E4),
        onSecondary: AppPalette.tinta,
        secondaryContainer: const Color(0xFF3B2349),
        onSecondaryContainer: AppPalette.cal,
        tertiary: AppPalette.luz,
        onTertiary: AppPalette.tinta,
        tertiaryContainer: AppPalette.luz,
        onTertiaryContainer: AppPalette.tinta,
        error: const Color(0xFFFF9A8B),
        onError: AppPalette.tinta,
        errorContainer: const Color(0xFF551712),
        onErrorContainer: const Color(0xFFFFB4A8),
        surface: AppPalette.noche,
        surfaceDim: const Color(0xFF100617),
        surfaceBright: const Color(0xFF4A2D5A),
        surfaceContainerLowest: const Color(0xFF100617),
        surfaceContainerLow: const Color(0xFF1F0F29),
        surfaceContainer: const Color(0xFF2A1536),
        surfaceContainerHigh: const Color(0xFF361D45),
        surfaceContainerHighest: const Color(0xFF442754),
        onSurface: AppPalette.cal,
        onSurfaceVariant: const Color(0xFFC9B7D4),
        outline: const Color(0xFF9A85A8),
        outlineVariant: const Color(0xFF3D264B),
        inverseSurface: AppPalette.cal,
        onInverseSurface: AppPalette.tinta,
        inversePrimary: p.zoclo(Brightness.light),
        shadow: Colors.black,
        scrim: Colors.black,
        surfaceTint: AppPalette.noche,
      );
    }
    // De día: el muro si se lee bien sobre la cal; si es una pintura clara
    // (cempasúchil, agua…), se usa su guardapolvo.
    final muro = p.muro(brillo);
    final principal = AppPalette.contraste(muro, AppPalette.cal) >= 4.6 ? muro : p.zoclo(brillo);
    final caja = Color.lerp(muro, AppPalette.cal, 0.80)!;
    return ColorScheme(
      brightness: brillo,
      primary: principal,
      onPrimary: AppPalette.cal,
      primaryContainer: caja,
      onPrimaryContainer: _hasta(p.zoclo(brillo), AppPalette.tinta, caja, 7),
      secondary: const Color(0xFF4A3B57),
      onSecondary: AppPalette.cal,
      secondaryContainer: const Color(0xFFEAE4EE),
      onSecondaryContainer: AppPalette.tinta,
      tertiary: const Color(0xFF8A5200),
      onTertiary: AppPalette.cal,
      tertiaryContainer: AppPalette.luz,
      onTertiaryContainer: AppPalette.tinta,
      error: const Color(0xFFC21F1F),
      onError: AppPalette.cal,
      errorContainer: const Color(0xFFFFD9D3),
      onErrorContainer: const Color(0xFF9B1B12),
      surface: AppPalette.cal,
      surfaceDim: const Color(0xFFE8E1EC),
      surfaceBright: AppPalette.cal,
      surfaceContainerLowest: AppPalette.cal,
      surfaceContainerLow: const Color(0xFFF8F5FA),
      surfaceContainer: const Color(0xFFF2EEF4),
      surfaceContainerHigh: const Color(0xFFE9E3ED),
      surfaceContainerHighest: const Color(0xFFDED5E3),
      onSurface: AppPalette.tinta,
      onSurfaceVariant: const Color(0xFF62566C),
      outline: const Color(0xFF85768F),
      outlineVariant: const Color(0xFFE3DBE8),
      inverseSurface: AppPalette.tinta,
      onInverseSurface: AppPalette.cal,
      inversePrimary: AppPalette.luz,
      shadow: AppPalette.tinta,
      scrim: AppPalette.tinta,
      surfaceTint: AppPalette.cal,
    );
  }

  /// Acerca [color] a [hacia] hasta que contraste [minimo] con [fondo].
  static Color _hasta(Color color, Color hacia, Color fondo, double minimo) {
    var c = color;
    for (var t = 0.0; t <= 1.0; t += 0.06) {
      c = Color.lerp(color, hacia, t)!;
      if (AppPalette.contraste(c, fondo) >= minimo) break;
    }
    return c;
  }

  static ThemeData get lightTheme => tema(Brightness.light);
  static ThemeData get darkTheme => tema(Brightness.dark);

  /// Tema con la pintura y el accesorio de Vidrín ganados como premio.
  static ThemeData tema(
    Brightness brillo, {
    Acento acento = Acento.cristal,
    AccesorioVidrin accesorio = AccesorioVidrin.ninguno,
  }) => _construir(esquema(brillo, acento), acento, accesorio);

  /// Letra de rótulo: títulos y cifras.
  static TextStyle rotulo(double tam, {FontWeight peso = FontWeight.w900, double alto = 0.98, double? letras}) =>
      TextStyle(
        fontFamily: letraTitulo,
        fontSize: tam,
        fontWeight: peso,
        height: alto,
        letterSpacing: letras ?? -tam * 0.006,
      );

  static TextStyle _texto(double tam, FontWeight peso, {double alto = 1.35, double letras = 0}) => TextStyle(
    fontFamily: letraTexto,
    fontSize: tam,
    fontWeight: peso,
    height: alto,
    letterSpacing: letras,
    // Cifras del mismo ancho: los importes quedan alineados.
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static ThemeData _construir(ColorScheme c, Acento acento, AccesorioVidrin accesorio) {
    final k = FachadaTheme.desde(c, acento.pintura);
    final oscuro = c.brightness == Brightness.dark;
    const pildora = StadiumBorder();
    const campo = _BordeCampo();
    const tamanoMinimo = Size(64, 50);
    final botonTexto = _texto(15.5, FontWeight.w700, alto: 1.2);
    final transparente = c.surface.withValues(alpha: 0);

    return ThemeData(
      useMaterial3: true,
      colorScheme: c,
      fontFamily: letraTexto,
      extensions: [
        k,
        PersonalizacionTema(accesorio: accesorio),
      ],
      scaffoldBackgroundColor: c.surface,
      canvasColor: c.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkRipple.splashFactory,
      splashColor: k.tinta.withValues(alpha: 0.10),
      highlightColor: k.tinta.withValues(alpha: 0.05),
      textTheme: TextTheme(
        displayLarge: rotulo(92, alto: 0.92),
        displayMedium: rotulo(68, alto: 0.94),
        displaySmall: rotulo(52, alto: 0.96),
        headlineLarge: rotulo(42),
        headlineMedium: rotulo(34, alto: 1.0),
        headlineSmall: rotulo(28, peso: FontWeight.w800, alto: 1.04),
        titleLarge: rotulo(24, peso: FontWeight.w800, alto: 1.1, letras: 0),
        titleMedium: _texto(16, FontWeight.w700, alto: 1.3, letras: -0.1),
        titleSmall: _texto(14.5, FontWeight.w700, alto: 1.3),
        bodyLarge: _texto(16, FontWeight.w400, alto: 1.45),
        bodyMedium: _texto(14.5, FontWeight.w400, alto: 1.42),
        bodySmall: _texto(13, FontWeight.w400, alto: 1.4),
        labelLarge: _texto(14.5, FontWeight.w700),
        labelMedium: _texto(12.5, FontWeight.w600),
        labelSmall: _texto(11.5, FontWeight.w600),
      ).apply(bodyColor: c.onSurface, displayColor: c.onSurface),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        surfaceTintColor: transparente,
        foregroundColor: c.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 64,
        titleSpacing: 20,
        titleTextStyle: rotulo(26, peso: FontWeight.w800, alto: 1.05).copyWith(color: c.onSurface),
      ),
      // Flecha de regreso dentro de un bloque: se atina fácil con el pulgar.
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => const _IconoRegresar(Icons.arrow_back_rounded),
        closeButtonIconBuilder: (context) => const _IconoRegresar(Icons.close_rounded),
      ),
      cardTheme: CardThemeData(
        color: c.surfaceContainer,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      // Campos llenos, sin borde; al escribir se marca con tinta.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceContainer,
        border: campo,
        enabledBorder: campo,
        disabledBorder: campo,
        focusedBorder: campo.copyWith(borderSide: BorderSide(color: k.tinta, width: 2.5)),
        errorBorder: campo.copyWith(borderSide: BorderSide(color: c.error, width: 2)),
        focusedErrorBorder: campo.copyWith(borderSide: BorderSide(color: c.error, width: 2.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        labelStyle: _texto(15, FontWeight.w500).copyWith(color: c.onSurfaceVariant),
        floatingLabelStyle: _texto(15.5, FontWeight.w600).copyWith(color: c.onSurfaceVariant),
        hintStyle: _texto(15, FontWeight.w400).copyWith(color: c.onSurfaceVariant),
        helperStyle: _texto(12.5, FontWeight.w500).copyWith(color: c.onSurfaceVariant),
        errorStyle: _texto(12.5, FontWeight.w600).copyWith(color: c.error),
        prefixIconColor: c.onSurfaceVariant,
        suffixIconColor: c.onSurfaceVariant,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: tamanoMinimo,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: pildora,
          iconSize: 20,
          elevation: 0,
          backgroundColor: k.tinta,
          foregroundColor: k.sobreTinta,
          disabledBackgroundColor: c.surfaceContainerHigh,
          disabledForegroundColor: c.onSurfaceVariant.withValues(alpha: 0.7),
          textStyle: botonTexto,
        ),
      ),
      // El secundario es un bloque suave, no un contorno.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: tamanoMinimo,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: pildora,
          iconSize: 20,
          foregroundColor: c.onSurface,
          backgroundColor: c.surfaceContainerHigh,
          side: BorderSide.none,
          textStyle: botonTexto,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: c.primary,
          shape: pildora,
          textStyle: _texto(14.5, FontWeight.w700),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48), highlightColor: k.tinta.withValues(alpha: 0.08)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: k.tinta,
        foregroundColor: k.sobreTinta,
        elevation: 0,
        highlightElevation: 0,
        shape: pildora,
        extendedTextStyle: botonTexto,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: k.barra,
        indicatorColor: k.luz,
        selectedIconTheme: IconThemeData(color: k.sobreLuz),
        unselectedIconTheme: IconThemeData(color: k.sobreBarra),
        selectedLabelTextStyle: _texto(12, FontWeight.w700).copyWith(color: k.sobreBarra),
        unselectedLabelTextStyle: _texto(12, FontWeight.w600).copyWith(color: k.sobreBarra),
        labelType: NavigationRailLabelType.all,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        backgroundColor: c.inverseSurface,
        contentTextStyle: _texto(14.5, FontWeight.w600).copyWith(color: c.onInverseSurface),
        actionTextColor: c.inversePrimary,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.onSurface,
        titleTextStyle: _texto(16, FontWeight.w600, alto: 1.3).copyWith(color: c.onSurface),
        subtitleTextStyle: _texto(13.5, FontWeight.w400, alto: 1.35).copyWith(color: c.onSurfaceVariant),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
        minVerticalPadding: 10,
        horizontalTitleGap: 14,
      ),
      chipTheme: ChipThemeData(
        shape: pildora,
        side: BorderSide.none,
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        // El color del texto sigue al estado: cal sobre tinta al elegir.
        color: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? k.tinta : c.surfaceContainerHigh,
        ),
        iconTheme: IconThemeData(color: c.onSurface, size: 18),
        labelStyle: _texto(14, FontWeight.w600, alto: 1.2).copyWith(color: _TintaChip(c.onSurface, k.sobreTinta)),
        secondaryLabelStyle: _texto(14, FontWeight.w700, alto: 1.2).copyWith(color: k.sobreTinta),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: c.surfaceContainerHigh,
          foregroundColor: c.onSurface,
          selectedBackgroundColor: k.tinta,
          selectedForegroundColor: k.sobreTinta,
          side: BorderSide.none,
          shape: pildora,
          textStyle: _texto(14, FontWeight.w700),
        ),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: rotulo(30, alto: 1.02).copyWith(color: c.onSurface),
        contentTextStyle: _texto(15.5, FontWeight.w400, alto: 1.45).copyWith(color: c.onSurface),
        backgroundColor: oscuro ? c.surfaceContainer : c.surface,
        surfaceTintColor: transparente,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioGrande)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: oscuro ? c.surfaceContainerHigh : c.surface,
        surfaceTintColor: transparente,
        elevation: 10,
        shadowColor: k.tinta.withValues(alpha: 0.35),
        textStyle: _texto(15, FontWeight.w600).copyWith(color: c.onSurface),
        labelTextStyle: WidgetStatePropertyAll(_texto(15, FontWeight.w600).copyWith(color: c.onSurface)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: c.inverseSurface, borderRadius: BorderRadius.circular(radioChico)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: _texto(13, FontWeight.w600).copyWith(color: c.onInverseSurface),
      ),
      // Interruptor de luz: encendido se prende la ventana amarilla.
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStatePropertyAll(transparente),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? k.tinta : c.surfaceContainerHighest,
        ),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? (oscuro ? k.muro : k.luz) : (oscuro ? c.onSurfaceVariant : c.surface),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 10,
        activeTrackColor: k.tinta,
        inactiveTrackColor: c.surfaceContainerHigh,
        thumbColor: k.tinta,
        overlayColor: k.tinta.withValues(alpha: 0.10),
        activeTickMarkColor: transparente,
        inactiveTickMarkColor: transparente,
        valueIndicatorColor: k.tinta,
        valueIndicatorTextStyle: _texto(14, FontWeight.w700).copyWith(color: k.sobreTinta),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(color: c.outline, width: 2),
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? k.tinta : null),
        checkColor: WidgetStatePropertyAll(k.sobreTinta),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? k.tinta : c.outline),
      ),
      badgeTheme: BadgeThemeData(backgroundColor: k.luz, textColor: k.sobreLuz, textStyle: _texto(11, FontWeight.w800)),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: oscuro ? c.surfaceContainerLow : c.surface,
        surfaceTintColor: transparente,
        elevation: 0,
        dragHandleColor: c.outlineVariant,
        dragHandleSize: const Size(46, 5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(radioGrande))),
      ),
      dividerTheme: DividerThemeData(color: c.outlineVariant, space: 1, thickness: 1.2),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: k.tinta,
        linearTrackColor: c.surfaceContainerHigh,
        circularTrackColor: transparente,
        linearMinHeight: 10,
        borderRadius: BorderRadius.circular(10),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: transparente,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: ShapeDecoration(color: k.tinta, shape: pildora),
        labelColor: k.sobreTinta,
        unselectedLabelColor: c.onSurface,
        overlayColor: WidgetStatePropertyAll(transparente),
        labelStyle: _texto(15, FontWeight.w700),
        unselectedLabelStyle: _texto(15, FontWeight.w600),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.primary,
        selectionHandleColor: c.primary,
        selectionColor: c.primary.withValues(alpha: 0.25),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}

/// Texto de los chips: tinta normal y cal cuando el chip está elegido.
class _TintaChip extends WidgetStateColor {
  _TintaChip(this.normal, this.elegido) : super(normal.toARGB32());
  final Color normal;
  final Color elegido;

  @override
  Color resolve(Set<WidgetState> s) => s.contains(WidgetState.selected) ? elegido : normal;
}

/// Ícono de regresar o cerrar dentro de un bloque redondeado.
class _IconoRegresar extends StatelessWidget {
  const _IconoRegresar(this.icono);
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: c.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
      child: Icon(icono, size: 22, color: c.onSurface),
    );
  }
}

/// Campo de texto: bloque lleno sin contorno, con la etiqueta adentro. Al
/// escribir se dibuja el marco de tinta, como el de una ventana.
class _BordeCampo extends InputBorder {
  const _BordeCampo({super.borderSide = BorderSide.none});

  static const double _radio = AppTheme.radio;

  // Con false, Material acomoda la etiqueta adentro del campo.
  @override
  bool get isOutline => false;

  @override
  _BordeCampo copyWith({BorderSide? borderSide}) => _BordeCampo(borderSide: borderSide ?? this.borderSide);

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(borderSide.width);

  @override
  _BordeCampo scale(double t) => _BordeCampo(borderSide: borderSide.scale(t));

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) =>
      a is _BordeCampo ? _BordeCampo(borderSide: BorderSide.lerp(a.borderSide, borderSide, t)) : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) =>
      b is _BordeCampo ? _BordeCampo(borderSide: BorderSide.lerp(borderSide, b.borderSide, t)) : super.lerpTo(b, t);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(_radio)));

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(borderSide.width), textDirection: textDirection);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0,
    double gapPercentage = 0,
    TextDirection? textDirection,
  }) {
    if (borderSide.style == BorderStyle.none || borderSide.width <= 0) return;
    final g = borderSide.width;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(g / 2), Radius.circular(_radio - g / 2)),
      borderSide.toPaint(),
    );
  }

  @override
  bool operator ==(Object other) => other is _BordeCampo && other.borderSide == borderSide;

  @override
  int get hashCode => borderSide.hashCode;
}

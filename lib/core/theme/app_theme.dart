import 'package:material_ui/material_ui.dart';

import 'acentos.dart';
import 'app_palette.dart';
import 'iconos.dart';
import 'showroom.dart';

/// Tema «Showroom»: una sala clara con hojas de vidrio encima. De noche la
/// sala se apaga y se enciende la orilla del vidrio.
///
/// Una sola letra (Host Grotesk, incluida en la app) en tamaños moderados. Lo
/// que separa las cosas es el aire y la hoja, no el tamaño ni el color.
class AppTheme {
  AppTheme._();

  static const String letra = 'HostGrotesk';

  /// Altura mínima de botones y campos táctiles (accesibilidad: ≥ 48 dp).
  static const double alturaMinimaTactil = 48;

  /// Radios: chico para piezas dentro de una hoja, medio para campos y filas,
  /// grande para las hojas.
  static const double radioChico = 12;
  static const double radio = 18;
  static const double radioGrande = 24;

  /// Margen de la página y espacio entre hojas.
  static const double margen = 16;
  static const double hueco = 12;

  static ColorScheme esquema(Showroom k) => ColorScheme(
    brightness: k.noche ? Brightness.dark : Brightness.light,
    primary: k.accion,
    onPrimary: k.sobreAccion,
    primaryContainer: k.suave,
    onPrimaryContainer: k.tinta,
    secondary: k.vidrio,
    onSecondary: AppPalette.tintaSobre(k.vidrio),
    secondaryContainer: k.exito.fondo,
    onSecondaryContainer: k.exito.contenido,
    tertiary: k.info.contenido,
    onTertiary: AppPalette.tintaSobre(k.info.contenido),
    tertiaryContainer: k.info.fondo,
    onTertiaryContainer: k.info.contenido,
    error: k.peligro.contenido,
    onError: k.noche ? AppPalette.paginaNoche : AppPalette.blanco,
    errorContainer: k.peligro.fondo,
    onErrorContainer: k.peligro.contenido,
    surface: k.pagina,
    surfaceDim: k.fondoAlto,
    surfaceBright: k.hoja,
    surfaceContainerLowest: k.hoja,
    surfaceContainerLow: k.hoja,
    surfaceContainer: k.hoja,
    surfaceContainerHigh: k.suave,
    surfaceContainerHighest: k.marcado,
    onSurface: k.tinta,
    onSurfaceVariant: k.tenue,
    outline: k.contexto,
    outlineVariant: k.linea,
    inverseSurface: k.accion,
    onInverseSurface: k.sobreAccion,
    inversePrimary: k.sobreAccion,
    shadow: AppPalette.tintaDia,
    scrim: AppPalette.paginaNoche,
    surfaceTint: k.pagina,
  );

  static ThemeData get lightTheme => tema(Brightness.light);
  static ThemeData get darkTheme => tema(Brightness.dark);

  /// Tema con el color del vidrio y el accesorio de Vidrín elegidos.
  static ThemeData tema(
    Brightness brillo, {
    Acento acento = Acento.cristal,
    AccesorioVidrin accesorio = AccesorioVidrin.ninguno,
  }) => _construir(Showroom.desde(brillo, acento.tinte), accesorio);

  /// Estilo de la letra. Entre más grande, más junta.
  static TextStyle texto(double tam, FontWeight peso, {double alto = 1.35, double? letras}) => TextStyle(
    fontFamily: letra,
    fontSize: tam,
    fontWeight: peso,
    height: alto,
    letterSpacing: letras ?? (tam >= 17 ? -tam * (tam >= 30 ? 0.036 : 0.020) : -tam * 0.004),
  );

  /// El mismo tema dentro de una hoja: ahí los campos, los chips y los botones
  /// secundarios van en el tono suave, porque el fondo ya es el de la hoja. Se
  /// calcula una vez por tema.
  static ThemeData enHoja(ThemeData tema) => _enHoja[tema] ??= _paraHoja(tema);
  static final Expando<ThemeData> _enHoja = Expando();

  static ThemeData _paraHoja(ThemeData tema) {
    final k = (tema.extension<Showroom>() ?? Showroom.desde(tema.brightness)).dentro();
    final otros = [
      for (final e in tema.extensions.values)
        if (e is! Showroom) e,
    ];
    return tema.copyWith(
      extensions: [k, ...otros],
      inputDecorationTheme: tema.inputDecorationTheme.copyWith(fillColor: k.relleno),
      chipTheme: tema.chipTheme.copyWith(color: _fondoChip(k)),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: tema.outlinedButtonTheme.style?.copyWith(backgroundColor: WidgetStatePropertyAll(k.relleno)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: tema.segmentedButtonTheme.style?.copyWith(backgroundColor: _fondoChip(k)),
      ),
    );
  }

  static WidgetStateProperty<Color?> _fondoChip(Showroom k) =>
      WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? k.accion : k.relleno);

  static ThemeData _construir(Showroom k, AccesorioVidrin accesorio) {
    final c = esquema(k);
    const pildora = StadiumBorder();
    const campo = _BordeCampo();
    const tamanoMinimo = Size(64, 50);
    final botonTexto = texto(15.5, FontWeight.w600, alto: 1.2);
    final transparente = k.pagina.withValues(alpha: 0);

    return ThemeData(
      useMaterial3: true,
      colorScheme: c,
      fontFamily: letra,
      extensions: [
        k,
        PersonalizacionTema(accesorio: accesorio),
      ],
      scaffoldBackgroundColor: k.pagina,
      canvasColor: k.pagina,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      splashFactory: InkSparkle.splashFactory,
      splashColor: k.tinta.withValues(alpha: 0.07),
      highlightColor: k.tinta.withValues(alpha: 0.04),
      iconTheme: IconThemeData(color: k.tinta, size: 22),
      textTheme: TextTheme(
        displayLarge: texto(54, FontWeight.w500, alto: 1.05),
        displayMedium: texto(44, FontWeight.w500, alto: 1.08),
        displaySmall: texto(36, FontWeight.w500, alto: 1.1),
        headlineLarge: texto(29, FontWeight.w500, alto: 1.14),
        headlineMedium: texto(24, FontWeight.w500, alto: 1.18, letras: -0.7),
        headlineSmall: texto(19.5, FontWeight.w600, alto: 1.24),
        titleLarge: texto(18, FontWeight.w600, alto: 1.28),
        titleMedium: texto(16, FontWeight.w600, alto: 1.3, letras: -0.14),
        titleSmall: texto(14.5, FontWeight.w600, alto: 1.3),
        bodyLarge: texto(16, FontWeight.w400, alto: 1.45),
        bodyMedium: texto(14.5, FontWeight.w400, alto: 1.42),
        bodySmall: texto(13, FontWeight.w400, alto: 1.4),
        labelLarge: texto(14.5, FontWeight.w600),
        labelMedium: texto(12.5, FontWeight.w500),
        labelSmall: texto(11, FontWeight.w500),
      ).apply(bodyColor: k.tinta, displayColor: k.tinta),
      appBarTheme: AppBarTheme(
        backgroundColor: k.pagina,
        surfaceTintColor: transparente,
        foregroundColor: k.tinta,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 60,
        leadingWidth: 62,
        titleSpacing: 14,
        iconTheme: IconThemeData(color: k.tinta, size: 21),
        actionsIconTheme: IconThemeData(color: k.tinta, size: 21),
        titleTextStyle: texto(18, FontWeight.w600, alto: 1.2).copyWith(color: k.tinta),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (context) => const _IconoRegresar(Iconos.atras),
        closeButtonIconBuilder: (context) => const _IconoRegresar(Iconos.cerrar),
      ),
      cardTheme: CardThemeData(
        color: k.hoja,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radioGrande)),
      ),
      // Campos llenos, sin borde; al escribir se marca la orilla.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: k.relleno,
        border: campo,
        enabledBorder: campo,
        disabledBorder: campo,
        focusedBorder: campo.copyWith(borderSide: BorderSide(color: k.vidrio, width: 1.8)),
        errorBorder: campo.copyWith(borderSide: BorderSide(color: k.peligro.canto, width: 1.6)),
        focusedErrorBorder: campo.copyWith(borderSide: BorderSide(color: k.peligro.canto, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        labelStyle: texto(15, FontWeight.w400).copyWith(color: k.tenue),
        floatingLabelStyle: texto(15.5, FontWeight.w500).copyWith(color: k.tenue),
        hintStyle: texto(15, FontWeight.w400).copyWith(color: k.tenue),
        helperStyle: texto(12.5, FontWeight.w400).copyWith(color: k.tenue),
        errorStyle: texto(12.5, FontWeight.w500).copyWith(color: k.peligro.contenido),
        prefixIconColor: k.tenue,
        suffixIconColor: k.tenue,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: tamanoMinimo,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: pildora,
          iconSize: 20,
          elevation: 0,
          backgroundColor: k.accion,
          foregroundColor: k.sobreAccion,
          disabledBackgroundColor: k.marcado,
          disabledForegroundColor: k.tenue,
          textStyle: botonTexto,
        ),
      ),
      // El secundario es una hoja, no un contorno.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: tamanoMinimo,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: pildora,
          iconSize: 20,
          foregroundColor: k.tinta,
          backgroundColor: k.relleno,
          side: BorderSide.none,
          textStyle: botonTexto,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: k.tinta,
          shape: pildora,
          textStyle: texto(14.5, FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          iconSize: 21,
          foregroundColor: k.tinta,
          highlightColor: k.tinta.withValues(alpha: 0.06),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: k.accion,
        foregroundColor: k.sobreAccion,
        elevation: 0,
        highlightElevation: 0,
        shape: pildora,
        extendedTextStyle: botonTexto,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: k.hoja,
        indicatorColor: k.suave,
        selectedIconTheme: IconThemeData(color: k.tinta, size: 22),
        unselectedIconTheme: IconThemeData(color: k.tenue, size: 22),
        selectedLabelTextStyle: texto(12, FontWeight.w600).copyWith(color: k.tinta),
        unselectedLabelTextStyle: texto(12, FontWeight.w500).copyWith(color: k.tenue),
        labelType: NavigationRailLabelType.all,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(margen, 0, margen, 14),
        backgroundColor: k.accion,
        contentTextStyle: texto(14.5, FontWeight.w500).copyWith(color: k.sobreAccion),
        actionTextColor: k.sobreAccion,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: k.tinta,
        titleTextStyle: texto(15.5, FontWeight.w500, alto: 1.3).copyWith(color: k.tinta),
        subtitleTextStyle: texto(13.5, FontWeight.w400, alto: 1.35).copyWith(color: k.tenue),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        minVerticalPadding: 11,
        horizontalTitleGap: 14,
      ),
      chipTheme: ChipThemeData(
        shape: pildora,
        side: BorderSide.none,
        showCheckmark: false,
        elevation: 0,
        pressElevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        // El color del texto sigue al estado: claro sobre oscuro al elegir.
        color: _fondoChip(k),
        iconTheme: IconThemeData(color: k.tinta, size: 17),
        labelStyle: texto(14, FontWeight.w500, alto: 1.2).copyWith(color: _TintaChip(k.tinta, k.sobreAccion)),
        secondaryLabelStyle: texto(14, FontWeight.w600, alto: 1.2).copyWith(color: k.sobreAccion),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: k.relleno,
          foregroundColor: k.tinta,
          selectedBackgroundColor: k.accion,
          selectedForegroundColor: k.sobreAccion,
          side: BorderSide.none,
          shape: pildora,
          textStyle: texto(14, FontWeight.w600),
        ),
      ),
      dialogTheme: DialogThemeData(
        titleTextStyle: texto(21, FontWeight.w600, alto: 1.2).copyWith(color: k.tinta),
        contentTextStyle: texto(15.5, FontWeight.w400, alto: 1.45).copyWith(color: k.noche ? k.tinta : k.tenue),
        backgroundColor: k.noche ? k.hoja : k.pagina,
        surfaceTintColor: transparente,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: k.noche ? k.suave : k.hoja,
        surfaceTintColor: transparente,
        elevation: 10,
        shadowColor: AppPalette.tintaDia.withValues(alpha: 0.28),
        textStyle: texto(15, FontWeight.w500).copyWith(color: k.tinta),
        labelTextStyle: WidgetStatePropertyAll(texto(15, FontWeight.w500).copyWith(color: k.tinta)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(color: k.accion, borderRadius: BorderRadius.circular(radioChico)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        textStyle: texto(13, FontWeight.w500).copyWith(color: k.sobreAccion),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStatePropertyAll(transparente),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? k.vidrio : k.marcado),
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? k.hoja : (k.noche ? k.tenue : k.hoja),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 5,
        activeTrackColor: k.vidrio,
        inactiveTrackColor: k.marcado,
        thumbColor: k.accion,
        overlayColor: k.tinta.withValues(alpha: 0.08),
        activeTickMarkColor: transparente,
        inactiveTickMarkColor: transparente,
        valueIndicatorColor: k.accion,
        valueIndicatorTextStyle: texto(14, FontWeight.w600).copyWith(color: k.sobreAccion),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
        side: BorderSide(color: k.contexto, width: 1.6),
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? k.accion : null),
        checkColor: WidgetStatePropertyAll(k.sobreAccion),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? k.accion : k.contexto),
      ),
      badgeTheme: BadgeThemeData(
        backgroundColor: k.vidrio,
        textColor: AppPalette.tintaSobre(k.vidrio),
        textStyle: texto(11, FontWeight.w600),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: k.pagina,
        surfaceTintColor: transparente,
        elevation: 0,
        dragHandleColor: k.marcado,
        dragHandleSize: const Size(40, 4.5),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      ),
      dividerTheme: DividerThemeData(color: k.linea, space: 1, thickness: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: k.vidrio,
        linearTrackColor: k.marcado,
        circularTrackColor: transparente,
        linearMinHeight: 5,
        borderRadius: BorderRadius.circular(5),
      ),
      tabBarTheme: TabBarThemeData(
        dividerColor: transparente,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: ShapeDecoration(color: k.accion, shape: pildora),
        labelColor: k.sobreAccion,
        unselectedLabelColor: k.tinta,
        overlayColor: WidgetStatePropertyAll(transparente),
        labelStyle: texto(14.5, FontWeight.w600),
        unselectedLabelStyle: texto(14.5, FontWeight.w500),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: k.vidrio,
        selectionHandleColor: k.vidrio,
        selectionColor: k.vidrio.withValues(alpha: 0.22),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}

/// Texto de los chips: tinta normal y claro cuando el chip está elegido.
class _TintaChip extends WidgetStateColor {
  _TintaChip(this.normal, this.elegido) : super(normal.toARGB32());
  final Color normal;
  final Color elegido;

  @override
  Color resolve(Set<WidgetState> s) => s.contains(WidgetState.selected) ? elegido : normal;
}

/// Regresar o cerrar: círculo de vidrio con su flecha.
class _IconoRegresar extends StatelessWidget {
  const _IconoRegresar(this.icono);
  final IconData icono;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    // Recorrido para quedar alineado con el margen de las hojas.
    return Transform.translate(
      offset: const Offset(7, 0),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: k.relleno, shape: BoxShape.circle),
        child: Icon(icono, size: 20, color: k.tinta),
      ),
    );
  }
}

/// Campo de texto: bloque lleno sin contorno, con la etiqueta adentro. Al
/// escribir se enciende su orilla.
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

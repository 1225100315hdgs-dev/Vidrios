import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

/// Un estado: su [canto] (la orilla de la hoja), el fondo suave y el texto que
/// se lee encima.
@immutable
class Tono {
  const Tono(this.fondo, this.contenido, this.canto);
  final Color fondo;
  final Color contenido;
  final Color canto;

  static Tono lerp(Tono a, Tono b, double t) => Tono(
    Color.lerp(a.fondo, b.fondo, t)!,
    Color.lerp(a.contenido, b.contenido, t)!,
    Color.lerp(a.canto, b.canto, t)!,
  );
}

/// Tokens de la identidad «Showroom»: sala, hojas de vidrio y cantos. Los
/// widgets los leen con `Showroom.of(context)`; así funcionan igual de día y
/// de noche.
@immutable
class Showroom extends ThemeExtension<Showroom> {
  const Showroom({
    required this.noche,
    required this.tinte,
    required this.pagina,
    required this.fondoAlto,
    required this.hoja,
    required this.relleno,
    required this.suave,
    required this.marcado,
    required this.linea,
    required this.tinta,
    required this.tenue,
    required this.accion,
    required this.sobreAccion,
    required this.vidrio,
    required this.contexto,
    required this.sombraHoja,
    required this.sombraFlotante,
    required this.exito,
    required this.advertencia,
    required this.peligro,
    required this.info,
    required this.neutro,
  });

  final bool noche;

  /// Color del vidrio elegido en Ajustes › Apariencia.
  final Tinte tinte;

  /// El piso de la sala y la pared del fondo, un poco más oscura.
  final Color pagina;
  final Color fondoAlto;

  /// Tarjeta.
  final Color hoja;

  /// Fondo de campos, chips y botones secundarios: el de la hoja cuando están
  /// sobre la página y el suave cuando ya están dentro de una hoja.
  final Color relleno;

  /// Relleno dentro de una hoja y uno más marcado.
  final Color suave;
  final Color marcado;
  final Color linea;

  final Color tinta;
  final Color tenue;

  /// Botón principal.
  final Color accion;
  final Color sobreAccion;

  /// Orilla del vidrio: avance, gráficas y lo que está activo.
  final Color vidrio;

  /// Lo que acompaña a [vidrio] en las gráficas (3:1 con la hoja).
  final Color contexto;

  final List<BoxShadow> sombraHoja;
  final List<BoxShadow> sombraFlotante;

  final Tono exito;
  final Tono advertencia;
  final Tono peligro;
  final Tono info;
  final Tono neutro;

  /// Filtro para que las piezas en 3D tomen el color del vidrio elegido.
  ColorFilter? get filtro => tinte.filtro;

  static Showroom of(BuildContext context) {
    final tema = Theme.of(context);
    return tema.extension<Showroom>() ?? Showroom.desde(tema.brightness);
  }

  factory Showroom.desde(Brightness brillo, [Tinte tinte = Tinte.cristal]) {
    final t = tinte.aplicar;
    if (brillo == Brightness.dark) {
      const p = AppPalette.tenueNoche;
      return Showroom(
        noche: true,
        tinte: tinte,
        pagina: AppPalette.paginaNoche,
        fondoAlto: AppPalette.fondoAltoNoche,
        hoja: AppPalette.hojaNoche,
        relleno: AppPalette.hojaNoche,
        suave: AppPalette.suaveNoche,
        marcado: AppPalette.marcadoNoche,
        linea: AppPalette.lineaNoche,
        tinta: AppPalette.tintaNoche,
        tenue: p,
        accion: AppPalette.tintaNoche,
        sobreAccion: AppPalette.paginaNoche,
        vidrio: _hasta(t(AppPalette.vidrioNoche), AppPalette.blanco, AppPalette.hojaNoche, 6),
        contexto: AppPalette.contextoNoche,
        sombraHoja: const [],
        sombraFlotante: const [BoxShadow(color: Color(0x99000000), blurRadius: 28, offset: Offset(0, 12))],
        exito: const Tono(Color(0xFF0E2B21), Color(0xFF7DF2C4), Color(0xFF3DF0AA)),
        advertencia: const Tono(Color(0xFF2E2211), Color(0xFFFFC987), Color(0xFFFFAE4A)),
        peligro: const Tono(Color(0xFF35191A), Color(0xFFFFA79C), Color(0xFFFF7364)),
        info: const Tono(Color(0xFF12253D), Color(0xFF97C8FF), Color(0xFF5AA9FF)),
        neutro: const Tono(AppPalette.suaveNoche, p, Color(0xFF5C6875)),
      );
    }
    final tenue = t(AppPalette.tenueDia);
    final sombra = t(const Color(0xFF0C3228));
    return Showroom(
      noche: false,
      tinte: tinte,
      pagina: t(AppPalette.paginaDia),
      fondoAlto: t(AppPalette.fondoAltoDia),
      hoja: AppPalette.hojaDia,
      relleno: AppPalette.hojaDia,
      suave: t(AppPalette.suaveDia),
      marcado: t(AppPalette.marcadoDia),
      linea: t(AppPalette.lineaDia),
      tinta: t(AppPalette.tintaDia),
      tenue: tenue,
      accion: t(AppPalette.accionDia),
      sobreAccion: AppPalette.blanco,
      vidrio: _hasta(t(AppPalette.vidrioDia), t(AppPalette.tintaDia), AppPalette.hojaDia, 4),
      contexto: t(AppPalette.contextoDia),
      sombraHoja: [
        BoxShadow(
          color: sombra.withValues(alpha: 0.13),
          blurRadius: 30,
          spreadRadius: -16,
          offset: const Offset(0, 16),
        ),
      ],
      sombraFlotante: [
        BoxShadow(
          color: sombra.withValues(alpha: 0.24),
          blurRadius: 32,
          spreadRadius: -12,
          offset: const Offset(0, 14),
        ),
      ],
      exito: const Tono(Color(0xFFDFF3EA), Color(0xFF0B6B47), Color(0xFF19A873)),
      advertencia: const Tono(Color(0xFFFBEFD6), Color(0xFF7D4F00), Color(0xFFE09A1E)),
      peligro: const Tono(Color(0xFFFBE4E0), Color(0xFFA02D20), Color(0xFFD8503F)),
      info: const Tono(Color(0xFFE1ECFB), Color(0xFF1C54A8), Color(0xFF3B7DE0)),
      neutro: Tono(t(AppPalette.suaveDia), tenue, t(const Color(0xFF9AA9A4))),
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

  /// Los mismos tokens para lo que va dentro de una hoja.
  Showroom dentro() => copyWith(relleno: suave);

  /// true si estos tokens son los de adentro de una hoja.
  bool get dentroDeHoja => relleno == suave;

  @override
  Showroom copyWith({Color? relleno}) => Showroom(
    noche: noche,
    tinte: tinte,
    pagina: pagina,
    fondoAlto: fondoAlto,
    hoja: hoja,
    relleno: relleno ?? this.relleno,
    suave: suave,
    marcado: marcado,
    linea: linea,
    tinta: tinta,
    tenue: tenue,
    accion: accion,
    sobreAccion: sobreAccion,
    vidrio: vidrio,
    contexto: contexto,
    sombraHoja: sombraHoja,
    sombraFlotante: sombraFlotante,
    exito: exito,
    advertencia: advertencia,
    peligro: peligro,
    info: info,
    neutro: neutro,
  );

  /// Interpola para que el paso del día a la noche sea suave.
  @override
  Showroom lerp(ThemeExtension<Showroom>? other, double t) {
    if (other is! Showroom) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Showroom(
      noche: t < 0.5 ? noche : other.noche,
      tinte: t < 0.5 ? tinte : other.tinte,
      pagina: l(pagina, other.pagina),
      fondoAlto: l(fondoAlto, other.fondoAlto),
      hoja: l(hoja, other.hoja),
      relleno: l(relleno, other.relleno),
      suave: l(suave, other.suave),
      marcado: l(marcado, other.marcado),
      linea: l(linea, other.linea),
      tinta: l(tinta, other.tinta),
      tenue: l(tenue, other.tenue),
      accion: l(accion, other.accion),
      sobreAccion: l(sobreAccion, other.sobreAccion),
      vidrio: l(vidrio, other.vidrio),
      contexto: l(contexto, other.contexto),
      sombraHoja: BoxShadow.lerpList(sombraHoja, other.sombraHoja, t)!,
      sombraFlotante: BoxShadow.lerpList(sombraFlotante, other.sombraFlotante, t)!,
      exito: Tono.lerp(exito, other.exito, t),
      advertencia: Tono.lerp(advertencia, other.advertencia, t),
      peligro: Tono.lerp(peligro, other.peligro, t),
      info: Tono.lerp(info, other.info, t),
      neutro: Tono.lerp(neutro, other.neutro, t),
    );
  }
}

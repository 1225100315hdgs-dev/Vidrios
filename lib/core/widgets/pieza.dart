import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';
import 'piezas_tabla.dart';

/// Qué es la pieza; decide cuál de las piezas en 3D se muestra.
enum TipoVano { ventana, puerta, cancel, espejo, barandal, division, domo, vitrina, hoja }

/// Una pieza con sus medidas (cm).
@immutable
class Vano {
  const Vano(this.ancho, this.alto, {this.hojas = 1, this.tipo = TipoVano.ventana});

  final double ancho;
  final double alto;

  /// En cuántas hojas se divide (corrediza = 2).
  final int hojas;
  final TipoVano tipo;

  /// «150 × 120 cm»
  String get medida => '${_corta(ancho)} × ${_corta(alto)} cm';
  static String _corta(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  bool operator ==(Object other) =>
      other is Vano && other.ancho == ancho && other.alto == alto && other.hojas == hojas && other.tipo == tipo;

  @override
  int get hashCode => Object.hash(ancho, alto, hojas, tipo);
}

/// Acomoda los vanos en [area] lo más grande posible, respetando la
/// proporción entre ellos, en una, dos o tres filas. Función pura, probada.
List<Rect> acomodarVanos(
  List<Vano> vanos,
  Size area, {
  double separacion = 8,
  double entreFilas = 8,
  double maxEscala = double.infinity,
  bool centrado = false,
}) {
  if (vanos.isEmpty || area.width <= 0 || area.height <= 0) return const [];
  var mejorEscala = -1.0;
  var mejorFilas = <List<int>>[];
  for (var filas = 1; filas <= math.min(3, vanos.length); filas++) {
    final porFila = (vanos.length / filas).ceil();
    final grupos = <List<int>>[
      for (var i = 0; i < vanos.length; i += porFila) [for (var j = i; j < math.min(i + porFila, vanos.length); j++) j],
    ];
    var escala = double.infinity;
    var altoTotal = 0.0;
    for (final g in grupos) {
      final ancho = g.fold(0.0, (s, i) => s + vanos[i].ancho);
      escala = math.min(escala, (area.width - separacion * (g.length - 1)) / ancho);
      altoTotal += g.fold(0.0, (s, i) => math.max(s, vanos[i].alto));
    }
    escala = math.min(escala, (area.height - entreFilas * (grupos.length - 1)) / altoTotal);
    if (escala > mejorEscala) {
      mejorEscala = escala;
      mejorFilas = grupos;
    }
  }
  final e = math.min(mejorEscala, maxEscala);
  if (e <= 0) return const [];
  final rects = List<Rect>.filled(vanos.length, Rect.zero);
  // De abajo hacia arriba, como paradas en el piso; pegadas a la derecha o al
  // centro.
  var piso = area.height;
  for (final g in mejorFilas.reversed) {
    final anchoFila = g.fold(0.0, (s, i) => s + vanos[i].ancho * e) + separacion * (g.length - 1);
    final altoFila = g.fold(0.0, (s, i) => math.max(s, vanos[i].alto * e));
    var x = centrado ? (area.width - anchoFila) / 2 : area.width - anchoFila;
    for (final i in g) {
      final w = vanos[i].ancho * e, h = vanos[i].alto * e;
      rects[i] = Rect.fromLTWH(x, piso - h, w, h);
      x += w + separacion;
    }
    piso -= altoFila + entreFilas;
  }
  return rects;
}

/// Dónde está cada pieza en 3D dentro de su imagen.
@immutable
class FichaPieza {
  const FichaPieza(this.razon, this.ancho, this.alto, this.frente);

  /// Ancho entre alto de la pieza real.
  final double razon;

  /// Tamaño de la imagen en pixeles.
  final double ancho;
  final double alto;

  /// Lugar que ocupa el frente de la pieza en la imagen (0 a 1); el resto es
  /// su grosor y su sombra.
  final Rect frente;
}

/// Lugar del frente de la pieza [nombre] dentro de su imagen.
Rect tablaFrente(String nombre) => tablaPiezas[nombre]?.frente ?? const Rect.fromLTRB(0, 0, 1, 1);

/// Elige la pieza en 3D que más se parece a un [Vano].
class Piezas3D {
  Piezas3D._();

  static String familia(Vano v) => switch (v.tipo) {
    TipoVano.ventana => 'ventana${v.hojas.clamp(1, 4)}',
    TipoVano.puerta => v.hojas >= 2 ? 'puerta2' : 'puerta1',
    TipoVano.cancel => 'cancel',
    TipoVano.espejo => 'espejo',
    TipoVano.barandal => 'barandal',
    TipoVano.division => 'division',
    TipoVano.domo => 'domo',
    TipoVano.vitrina => 'vitrina',
    TipoVano.hoja => 'hoja',
  };

  /// Nombre de la imagen de la familia con la proporción más cercana.
  static String imagen(Vano v) {
    final prefijo = '${familia(v)}_';
    final razon = v.alto <= 0 ? 1.0 : v.ancho / v.alto;
    var mejor = 'ventana2_140';
    var distancia = double.infinity;
    for (final e in tablaPiezas.entries) {
      if (!e.key.startsWith(prefijo)) continue;
      final d = (math.log(math.max(razon, 0.05)) - math.log(e.value.razon)).abs();
      if (d < distancia) {
        distancia = d;
        mejor = e.key;
      }
    }
    return mejor;
  }

  /// Las medidas de la pieza como se ven en su imagen. Está un poco girada: se
  /// ve más angosta y, entre más ancha, su orilla más cercana se ve más alta.
  /// Todas quedan a la misma escala.
  static Vano vista(Vano v) {
    const giro = 0.70;
    final ficha = tablaPiezas[imagen(v)];
    if (ficha == null) return v;
    final f = ficha.frente;
    final proporcion = (f.width * ficha.ancho) / (f.height * ficha.alto);
    return Vano(v.ancho * giro, v.alto * giro * ficha.razon / proporcion, hojas: v.hojas, tipo: v.tipo);
  }

  static String ruta(String nombre, {required bool noche}) => 'assets/piezas/$nombre${noche ? '_noche' : ''}.webp';
}

/// Una de las piezas en 3D. De día toma el color del vidrio elegido en
/// Apariencia; de noche se enciende su orilla con [luz].
class ImagenPieza extends StatelessWidget {
  const ImagenPieza(
    this.nombre, {
    super.key,
    this.luz,
    this.ajuste = BoxFit.contain,
    this.alineacion = Alignment.center,
    this.tenir = true,
    this.filtro,
    this.ancho,
    this.alto,
  });

  /// Para que una pieza conserve el verde natural del cristal.
  static const ColorFilter sinFiltro = ColorFilter.mode(Color(0x00000000), BlendMode.dst);

  final String nombre;

  /// Color de la orilla de noche; si no se da, luz blanca.
  final Color? luz;
  final BoxFit ajuste;
  final AlignmentGeometry alineacion;

  /// Con false conserva su color real (vidrio bronce, humo, azul…).
  final bool tenir;

  /// Filtro de color propio, en lugar del elegido en Apariencia.
  final ColorFilter? filtro;
  final double? ancho;
  final double? alto;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final imagen = Image.asset(
      Piezas3D.ruta(nombre, noche: k.noche),
      width: ancho,
      height: alto,
      fit: ajuste,
      alignment: alineacion,
      color: k.noche ? luz : null,
      colorBlendMode: k.noche && luz != null ? BlendMode.modulate : null,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      // Es un adorno: si faltara la imagen, la pantalla sigue igual.
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    final color = filtro ?? (tenir ? k.filtro : null);
    return k.noche || color == null || identical(color, sinFiltro)
        ? imagen
        : ColorFiltered(colorFilter: color, child: imagen);
  }
}

/// Una pieza en 3D centrada por su frente en la caja que le dan. La sombra y el
/// grosor pueden salirse un poco. [grabado] va encima, al centro del vidrio.
class PiezaCentrada extends StatelessWidget {
  const PiezaCentrada(
    this.nombre, {
    super.key,
    this.parte = 0.8,
    this.luz,
    this.tenir = true,
    this.filtro,
    this.grabado,
  });

  final String nombre;

  /// Qué tanto de la caja ocupa el frente (0 a 1).
  final double parte;
  final Color? luz;
  final bool tenir;
  final ColorFilter? filtro;
  final Widget? grabado;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) {
      final ficha = tablaPiezas[nombre] ?? const FichaPieza(1, 480, 480, Rect.fromLTRB(0, 0, 1, 1));
      final f = ficha.frente;
      final w = caja.maxWidth.isFinite ? caja.maxWidth : 120.0;
      final h = caja.maxHeight.isFinite ? caja.maxHeight : w;
      final e = math.min(w * parte / (f.width * ficha.ancho), h * parte / (f.height * ficha.alto));
      final frente = Rect.fromCenter(
        center: Offset(w / 2, h / 2),
        width: f.width * ficha.ancho * e,
        height: f.height * ficha.alto * e,
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: frente.left - f.left * ficha.ancho * e,
            top: frente.top - f.top * ficha.alto * e,
            width: ficha.ancho * e,
            height: ficha.alto * e,
            child: ImagenPieza(nombre, luz: luz, tenir: tenir, filtro: filtro, ajuste: BoxFit.fill),
          ),
          if (grabado != null)
            Positioned.fromRect(
              rect: frente,
              child: Center(child: grabado),
            ),
        ],
      );
    },
  );
}

/// Las piezas de un trabajo paradas en el showroom, a escala entre ellas. Con
/// [medidas] cada una lleva las suyas.
class EscenaPiezas extends StatelessWidget {
  const EscenaPiezas({
    super.key,
    required this.vanos,
    this.luz,
    this.medidas = false,
    this.firmes,
    this.margen = const EdgeInsets.fromLTRB(28, 12, 34, 22),
  });

  final List<Vano> vanos;
  final Color? luz;
  final bool medidas;

  /// Cuántas ya están puestas; las que siguen se ven translúcidas, como lo que
  /// todavía falta agregar. Si no se da, todas.
  final int? firmes;

  /// Aire alrededor, para el grosor y las sombras.
  final EdgeInsets margen;

  @override
  Widget build(BuildContext context) {
    final estilo = Theme.of(context).textTheme.labelMedium;
    final conMedidas = medidas && vanos.length <= 4;
    return LayoutBuilder(
      builder: (context, caja) {
        final letrero = conMedidas ? 22.0 : 0.0;
        final area = Size(caja.maxWidth - margen.horizontal, caja.maxHeight - margen.vertical - letrero);
        final rects = acomodarVanos(
          [for (final v in vanos) Piezas3D.vista(v)],
          area,
          separacion: vanos.length > 1 ? math.min(26, caja.maxWidth * 0.06) : 0,
          entreFilas: 14 + letrero,
          centrado: true,
        );
        // Las de atrás (arriba) primero, para que las de adelante las tapen.
        final orden = [for (var i = 0; i < rects.length; i++) i]
          ..sort((a, b) => rects[a].bottom.compareTo(rects[b].bottom));
        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (final i in orden) ...[
              Positioned.fromRect(
                rect: PiezaAjustada.lugar(vanos[i], rects[i].shift(Offset(margen.left, margen.top + letrero))),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 260),
                  opacity: i < (firmes ?? vanos.length) ? 1 : 0.42,
                  child: ImagenPieza(Piezas3D.imagen(vanos[i]), luz: luz, ajuste: BoxFit.fill),
                ),
              ),
              if (conMedidas)
                Positioned(
                  left: margen.left + rects[i].left - 10,
                  width: math.max(rects[i].width + 20, 60),
                  top: margen.top + rects[i].top - 2,
                  height: letrero,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Text(vanos[i].medida, maxLines: 1, style: estilo),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// Una pieza cuyo frente ocupa exactamente la caja que le dan: el grosor y la
/// sombra quedan afuera. Sirve para ponerle cotas.
class PiezaAjustada extends StatelessWidget {
  const PiezaAjustada(this.vano, {super.key, this.luz});

  final Vano vano;
  final Color? luz;

  /// De dónde a dónde va la imagen para que su frente quede en [r].
  static Rect lugar(Vano v, Rect r) {
    final f = tablaFrente(Piezas3D.imagen(v));
    final w = r.width / f.width, h = r.height / f.height;
    return Rect.fromLTWH(r.left - f.left * w, r.top - f.top * h, w, h);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) => Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: lugar(vano, Offset.zero & caja.biggest),
          child: ImagenPieza(Piezas3D.imagen(vano), luz: luz, ajuste: BoxFit.fill),
        ),
      ],
    ),
  );
}

/// La muestra chica de una pieza, para listas y botones.
class MuestraPieza extends StatelessWidget {
  const MuestraPieza(this.vano, {super.key, this.luz, this.ancho = 92, this.alto = 92});

  final Vano vano;
  final Color? luz;
  final double ancho;
  final double alto;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: ancho,
    height: alto,
    child: EscenaPiezas(
      vanos: [vano],
      luz: luz,
      margen: EdgeInsets.fromLTRB(ancho * 0.16, alto * 0.16, ancho * 0.18, alto * 0.18),
    ),
  );
}

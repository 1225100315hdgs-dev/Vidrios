import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/fachada_theme.dart';
import 'animaciones.dart';

/// Identidad «Fachadas»: las piezas de vidrio se dibujan como ventanas en la
/// pared de una casa, a escala con sus medidas reales, y su luz dice en qué
/// va el trabajo.

/// Qué tan encendidas están las ventanas.
enum LuzVentana {
  /// Solo el trazo: todavía es un borrador.
  trazo,

  /// Con vidrio, sin luz: lista, falta mandarla.
  apagada,

  /// Media luz: el cliente la está viendo.
  media,

  /// Encendida: aprobada.
  encendida,

  /// Cerrada: rechazada o vencida.
  cerrada,
}

/// Cómo se dibuja la pieza.
enum TipoVano { ventana, puerta, espejo, barandal }

/// Un hueco en la pared con sus medidas (cm).
@immutable
class Vano {
  const Vano(this.ancho, this.alto, {this.hojas = 1, this.tipo = TipoVano.ventana, this.luz});

  final double ancho;
  final double alto;

  /// En cuántas hojas se divide (corrediza = 2).
  final int hojas;
  final TipoVano tipo;

  /// Luz propia; si no se da, la de todo el dibujo.
  final LuzVentana? luz;

  Vano conLuz(LuzVentana l) => Vano(ancho, alto, hojas: hojas, tipo: tipo, luz: l);

  @override
  bool operator ==(Object other) =>
      other is Vano &&
      other.ancho == ancho &&
      other.alto == alto &&
      other.hojas == hojas &&
      other.tipo == tipo &&
      other.luz == luz;

  @override
  int get hashCode => Object.hash(ancho, alto, hojas, tipo, luz);
}

/// Acomoda los vanos en [area] lo más grande posible, respetando la
/// proporción entre ellos, en una, dos o tres filas. Función pura, probada.
List<Rect> acomodarVanos(List<Vano> vanos, Size area, {double separacion = 8, double maxEscala = double.infinity}) {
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
    escala = math.min(escala, (area.height - separacion * (grupos.length - 1)) / altoTotal);
    if (escala > mejorEscala) {
      mejorEscala = escala;
      mejorFilas = grupos;
    }
  }
  final e = math.min(mejorEscala, maxEscala);
  if (e <= 0) return const [];
  final rects = List<Rect>.filled(vanos.length, Rect.zero);
  // De abajo hacia arriba y pegadas a la derecha, como apoyadas en el
  // guardapolvo.
  var piso = area.height;
  for (final g in mejorFilas.reversed) {
    final anchoFila = g.fold(0.0, (s, i) => s + vanos[i].ancho * e) + separacion * (g.length - 1);
    final altoFila = g.fold(0.0, (s, i) => math.max(s, vanos[i].alto * e));
    var x = area.width - anchoFila;
    for (final i in g) {
      final w = vanos[i].ancho * e, h = vanos[i].alto * e;
      rects[i] = Rect.fromLTWH(x, piso - h, w, h);
      x += w + separacion;
    }
    piso -= altoFila + separacion;
  }
  return rects;
}

/// Dibuja los [vanos] a escala. [encendido] va de 0 a 1 y prende las ventanas
/// una por una.
class PintorVentanas extends CustomPainter {
  const PintorVentanas({
    required this.vanos,
    required this.estado,
    required this.marco,
    required this.luz,
    required this.apagado,
    this.encendido = 1,
    this.separacion = 8,
    this.grosor = 3,
    this.maxEscala = double.infinity,
  });

  final List<Vano> vanos;
  final LuzVentana estado;

  /// Color del marco (la tinta de la pared).
  final Color marco;
  final Color luz;
  final Color apagado;
  final double encendido;
  final double separacion;
  final double grosor;
  final double maxEscala;

  @override
  void paint(Canvas canvas, Size size) {
    final rects = acomodarVanos(vanos, size, separacion: separacion, maxEscala: maxEscala);
    for (var i = 0; i < rects.length; i++) {
      // Cada ventana se prende un poco después que la anterior.
      final desde = rects.length <= 1 ? 0.0 : i / rects.length * 0.6;
      final t = ((encendido - desde) / 0.4).clamp(0.0, 1.0);
      _vano(canvas, rects[i], vanos[i], t);
    }
  }

  void _vano(Canvas canvas, Rect r, Vano v, double t) {
    final estado = v.luz ?? this.estado;
    final g = math.max(1.4, math.min(grosor, r.shortestSide * 0.08));
    final tinta = Paint()..color = marco;
    if (estado == LuzVentana.trazo) {
      _trazo(canvas, r.deflate(g / 2), g);
      return;
    }
    final hojas = v.tipo == TipoVano.barandal ? math.max(2, v.hojas) : math.max(1, v.hojas);
    canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(g * 0.7)), tinta);
    final anchoHoja = (r.width - g * (hojas + 1)) / hojas;
    if (anchoHoja <= 0) return;
    for (var i = 0; i < hojas; i++) {
      final h = Rect.fromLTWH(r.left + g + i * (anchoHoja + g), r.top + g, anchoHoja, r.height - g * 2);
      final relleno = switch (estado) {
        LuzVentana.encendida => Color.lerp(apagado, luz, t)!,
        LuzVentana.cerrada => Color.lerp(marco, apagado, 0.55)!,
        _ => apagado,
      };
      canvas.drawRect(h, Paint()..color = relleno);
      if (estado == LuzVentana.media) {
        canvas.drawPath(
          Path()
            ..moveTo(h.left, h.bottom)
            ..lineTo(h.right, h.bottom - h.height * t)
            ..lineTo(h.right, h.bottom)
            ..close(),
          Paint()..color = luz,
        );
      }
      if (estado == LuzVentana.apagada || v.tipo == TipoVano.espejo) _reflejo(canvas, h);
      if (v.tipo == TipoVano.puerta) {
        // Jaladera vertical.
        final alto = h.height * 0.22;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(h.right - g * 2.6, h.center.dy - alto / 2, g * 1.1, alto),
            Radius.circular(g),
          ),
          tinta,
        );
      }
    }
    if (estado == LuzVentana.cerrada) {
      final cruz = Paint()
        ..color = marco
        ..strokeWidth = g
        ..strokeCap = StrokeCap.butt;
      canvas
        ..drawLine(r.topLeft, r.bottomRight, cruz)
        ..drawLine(r.topRight, r.bottomLeft, cruz);
    }
  }

  void _reflejo(Canvas canvas, Rect h) {
    canvas
      ..save()
      ..clipRect(h);
    final p = Path()
      ..moveTo(h.left + h.width * 0.10, h.bottom)
      ..lineTo(h.left + h.width * 0.66, h.top)
      ..lineTo(h.left + h.width * 0.94, h.top)
      ..lineTo(h.left + h.width * 0.38, h.bottom)
      ..close();
    canvas
      ..drawPath(p, Paint()..color = AppPalette.cal.withValues(alpha: 0.16))
      ..restore();
  }

  void _trazo(Canvas canvas, Rect r, double g) {
    final p = Paint()
      ..color = marco
      ..style = PaintingStyle.stroke
      ..strokeWidth = g * 0.85;
    void linea(Offset a, Offset b) {
      final largo = (b - a).distance;
      final paso = math.max(6.0, g * 3.2);
      final n = math.max(1, (largo / paso).round());
      for (var i = 0; i < n; i++) {
        canvas.drawLine(Offset.lerp(a, b, i / n)!, Offset.lerp(a, b, (i + 0.58) / n)!, p);
      }
    }

    linea(r.topLeft, r.topRight);
    linea(r.topRight, r.bottomRight);
    linea(r.bottomRight, r.bottomLeft);
    linea(r.bottomLeft, r.topLeft);
  }

  @override
  bool shouldRepaint(PintorVentanas old) =>
      old.encendido != encendido ||
      old.estado != estado ||
      old.marco != marco ||
      old.luz != luz ||
      old.apagado != apagado ||
      old.vanos.length != vanos.length ||
      !_iguales(old.vanos, vanos);

  static bool _iguales(List<Vano> a, List<Vano> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Las ventanas de un trabajo, con su luz. Al pasar a encendida se prenden
/// una por una.
class Ventanas extends StatelessWidget {
  const Ventanas({
    super.key,
    required this.vanos,
    required this.estado,
    this.marco,
    this.separacion = 8,
    this.grosor = 3,
    this.maxEscala = double.infinity,
  });

  final List<Vano> vanos;
  final LuzVentana estado;

  /// Si no se da, la tinta del texto alrededor.
  final Color? marco;
  final double separacion;
  final double grosor;
  final double maxEscala;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final color = marco ?? Theme.of(context).colorScheme.onSurface;
    Widget pinta(double t) => CustomPaint(
      size: Size.infinite,
      painter: PintorVentanas(
        vanos: vanos,
        estado: estado,
        marco: color,
        luz: k.luz,
        apagado: k.vidrioApagado,
        encendido: t,
        separacion: separacion,
        grosor: grosor,
        maxEscala: maxEscala,
      ),
    );
    if (MediaQuery.disableAnimationsOf(context) || (estado != LuzVentana.encendida && estado != LuzVentana.media)) {
      return pinta(1);
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(estado),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + 90 * math.min(vanos.length, 6)),
      curve: Curves.easeOut,
      builder: (_, t, _) => pinta(t),
    );
  }
}

/// La ventana de cruceta de la marca. Encendida es el «sí» de la app: el
/// botón de cotizar, el logotipo y los íconos protagonistas.
class VentanaMarca extends StatelessWidget {
  const VentanaMarca({super.key, this.tam = 60, this.encendida = true, this.marco, this.child, this.fondo});

  final double tam;
  final bool encendida;

  /// Color del marco y la cruceta; si no se da, la tinta del tema.
  final Color? marco;

  /// Ícono al centro (sin él se ve la cruceta).
  final Widget? child;
  final Color? fondo;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final borde = marco ?? k.tinta;
    return SizedBox.square(
      dimension: tam,
      child: CustomPaint(
        painter: _PintorCruceta(
          marco: borde,
          vidrio: fondo ?? (encendida ? k.luz : k.vidrioApagado),
          cruceta: child == null,
        ),
        child: child == null
            ? null
            : Center(
                child: IconTheme.merge(
                  data: IconThemeData(color: encendida ? k.sobreLuz : AppPalette.cal, size: tam * 0.48),
                  child: child!,
                ),
              ),
      ),
    );
  }
}

class _PintorCruceta extends CustomPainter {
  const _PintorCruceta({required this.marco, required this.vidrio, required this.cruceta});
  final Color marco;
  final Color vidrio;
  final bool cruceta;

  @override
  void paint(Canvas canvas, Size s) {
    final g = s.width * 0.075;
    final fuera = RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.width * 0.26));
    final dentro = RRect.fromRectAndRadius((Offset.zero & s).deflate(g), Radius.circular(s.width * 0.26 - g));
    final tinta = Paint()..color = marco;
    canvas
      ..drawRRect(fuera, tinta)
      ..drawRRect(dentro, Paint()..color = vidrio);
    if (!cruceta) return;
    canvas
      ..drawRect(Rect.fromCenter(center: s.center(Offset.zero), width: g, height: s.height - g), tinta)
      ..drawRect(Rect.fromCenter(center: s.center(Offset.zero), width: s.width - g, height: g), tinta);
  }

  @override
  bool shouldRepaint(_PintorCruceta old) => old.marco != marco || old.vidrio != vidrio || old.cruceta != cruceta;
}

/// Avance como una hilera de ventanas que se van encendiendo (0 a 1).
class HileraVentanas extends StatelessWidget {
  const HileraVentanas({super.key, required this.valor, this.alto = 16, this.ventanas = 14});

  final double valor;
  final double alto;
  final int ventanas;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final v = valor.isNaN ? 0.0 : valor.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()} %',
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: v),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, x, _) => CustomPaint(
            painter: _PintorHilera(valor: x, n: ventanas, marco: c.onSurface, luz: k.luz, apagado: c.outlineVariant),
          ),
        ),
      ),
    );
  }
}

class _PintorHilera extends CustomPainter {
  const _PintorHilera({
    required this.valor,
    required this.n,
    required this.marco,
    required this.luz,
    required this.apagado,
  });
  final double valor;
  final int n;
  final Color marco;
  final Color luz;
  final Color apagado;

  @override
  void paint(Canvas canvas, Size s) {
    const hueco = 4.0;
    final w = (s.width - hueco * (n - 1)) / n;
    if (w <= 2) return;
    final prendidas = valor * n;
    for (var i = 0; i < n; i++) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(i * (w + hueco), 0, w, s.height), const Radius.circular(4));
      final parte = (prendidas - i).clamp(0.0, 1.0);
      if (parte <= 0) {
        canvas.drawRRect(r, Paint()..color = apagado);
        continue;
      }
      canvas
        ..drawRRect(r, Paint()..color = marco)
        ..save()
        ..clipRRect(r.deflate(2));
      canvas
        ..drawRect(Rect.fromLTWH(r.left, 0, w * parte, s.height), Paint()..color = luz)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_PintorHilera old) =>
      old.valor != valor || old.n != n || old.marco != marco || old.luz != luz || old.apagado != apagado;
}

/// Punto de luz: prendido o apagado, junto a un estado.
class PuntoLuz extends StatelessWidget {
  const PuntoLuz({super.key, required this.estado, this.tam = 14, this.marco});

  final LuzVentana estado;
  final double tam;
  final Color? marco;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    return SizedBox.square(
      dimension: tam,
      child: CustomPaint(
        painter: PintorVentanas(
          vanos: const [Vano(1, 1)],
          estado: estado,
          marco: marco ?? DefaultTextStyle.of(context).style.color ?? k.tinta,
          luz: k.luz,
          apagado: k.vidrioApagado,
          grosor: 2,
        ),
      ),
    );
  }
}

/// Muestra [child] solo si las animaciones continuas están permitidas; se usa
/// en adornos que se mueven solos.
bool puedeMoverse(BuildContext context) => AnimacionesContinuas.en(context);

/// Casita con una pintura: para elegir color en Apariencia y para los
/// premios. Con [bloqueada] tiene la ventana cerrada y un candado.
class CasaPintura extends StatelessWidget {
  const CasaPintura(this.pintura, {super.key, this.tam = 64, this.bloqueada = false, this.elegida = false});

  final Pintura pintura;
  final double tam;
  final bool bloqueada;

  /// La elegida tiene la luz prendida.
  final bool elegida;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final k = FachadaTheme.of(context);
    final tinta = pintura.tinta(b);
    return ClipRRect(
      borderRadius: BorderRadius.circular(tam * 0.26),
      child: SizedBox.square(
        dimension: tam,
        child: ColoredBox(
          color: pintura.muro(b),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: bloqueada
                      ? Icon(Icons.lock_rounded, size: tam * 0.34, color: tinta)
                      : SizedBox(
                          width: tam * 0.42,
                          height: tam * 0.44,
                          child: CustomPaint(
                            painter: PintorVentanas(
                              vanos: const [Vano(100, 105, hojas: 2)],
                              estado: elegida ? LuzVentana.encendida : LuzVentana.apagada,
                              marco: tinta,
                              luz: k.luz,
                              apagado: k.vidrioApagado,
                            ),
                          ),
                        ),
                ),
              ),
              SizedBox(
                height: tam * 0.17,
                width: tam,
                child: ColoredBox(color: pintura.zoclo(b)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ventana que se llena de luz de abajo hacia arriba según [valor]; con 1
/// queda encendida por completo. Para logros y avances sueltos.
class VentanaAvance extends StatelessWidget {
  const VentanaAvance({super.key, required this.valor, required this.icono, this.tam = 72});

  final double valor;
  final IconData icono;
  final double tam;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final v = valor.isNaN ? 0.0 : valor.clamp(0.0, 1.0);
    final lleno = v >= 1;
    final radio = tam * 0.26, grosor = tam * 0.06;
    return Container(
      width: tam,
      height: tam,
      padding: EdgeInsets.all(grosor),
      decoration: BoxDecoration(
        color: lleno ? c.onSurface : c.outlineVariant,
        borderRadius: BorderRadius.circular(radio),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radio - grosor),
        child: ColoredBox(
          color: c.surface,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: v,
                  widthFactor: 1,
                  child: ColoredBox(color: lleno ? k.luz : k.luz.withValues(alpha: 0.75)),
                ),
              ),
              Icon(icono, size: tam * 0.44, color: lleno || v > 0.6 ? k.sobreLuz : c.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

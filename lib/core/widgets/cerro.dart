import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/fachada_theme.dart';

/// El cerro de casas: la firma de la app. Las ventanas se encienden según
/// [progreso] (por ejemplo, el avance de la meta del mes). De día las casas
/// se ven con sus colores; de noche, oscuras y con la luz prendida.
class Cerro extends StatelessWidget {
  const Cerro({super.key, required this.progreso, this.semilla = 11, this.alto = 230, this.animar = true});

  /// 0 = todo apagado, 1 = todas las ventanas encendidas.
  final double progreso;

  /// Mismo número, mismo cerro: cada negocio tiene el suyo.
  final int semilla;
  final double alto;
  final bool animar;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final noche = Theme.of(context).brightness == Brightness.dark;
    final v = progreso.isNaN ? 0.0 : progreso.clamp(0.0, 1.0);
    return SizedBox(
      height: alto,
      width: double.infinity,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: animar && !MediaQuery.disableAnimationsOf(context) ? 0 : v, end: v),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeOutCubic,
          builder: (_, p, _) => CustomPaint(
            painter: PintorCerro(progreso: p, semilla: semilla, noche: noche, luz: k.luz, cielo: k.cielo),
          ),
        ),
      ),
    );
  }
}

class _Casa {
  _Casa(this.caja, this.altoVisible, this.pintura);
  final Rect caja;
  final double altoVisible;
  final Pintura pintura;
  final List<_VentanaCasa> ventanas = [];
}

class _VentanaCasa {
  _VentanaCasa(this.caja, this.orden);
  final Rect caja;

  /// Turno para encenderse, de 0 a 1.
  double orden;
}

class PintorCerro extends CustomPainter {
  const PintorCerro({
    required this.progreso,
    required this.semilla,
    required this.noche,
    required this.luz,
    required this.cielo,
  });

  final double progreso;
  final int semilla;
  final bool noche;
  final Color luz;
  final Color cielo;

  // El trazo del cerro solo depende del tamaño y la semilla: se guarda para
  // no calcularlo en cada cuadro de la animación.
  static final Map<(int, int, int), List<_Casa>> _memoria = {};

  static List<_Casa> _trazar(Size s, int semilla) {
    final llave = (s.width.round(), s.height.round(), semilla);
    final hecho = _memoria[llave];
    if (hecho != null) return hecho;
    if (_memoria.length > 12) _memoria.clear();
    final r = math.Random(semilla);
    final casas = <_Casa>[];
    const filas = 6;
    final pinturas = Pintura.calle;
    for (var f = 0; f < filas; f++) {
      final base = s.height * 0.40 + f * (s.height * 0.62 / (filas - 0.6));
      final ancho = 31.0 + f * 7, alto = 33.0 + f * 8;
      var x = -r.nextDouble() * 22;
      Pintura? anterior;
      while (x < s.width) {
        final w = ancho * (0.8 + r.nextDouble() * 0.7);
        final h = alto * (0.85 + r.nextDouble() * 0.75);
        // La loma sube hacia la derecha en las filas de atrás.
        final loma =
            (1 - f / filas) *
            s.height *
            0.30 *
            math.exp(-math.pow((x + w / 2 - s.width * 0.68) / (s.width * 0.30), 2).toDouble());
        Pintura p;
        do {
          p = pinturas[r.nextInt(pinturas.length)];
        } while (p == anterior);
        anterior = p;
        casas.add(_Casa(Rect.fromLTWH(x, base - loma - h + 18, w, h + s.height), h, p));
        x += w - 0.5;
      }
    }
    final todas = <_VentanaCasa>[];
    for (final c in casas) {
      final w = c.caja.width;
      final columnas = w > 44 ? (r.nextDouble() > 0.35 ? 3 : 2) : (r.nextDouble() > 0.5 ? 2 : 1);
      final pisos = c.altoVisible > 62 ? 2 : 1;
      final vw = math.max(4.5, w * 0.16), vh = vw * (1.3 + r.nextDouble() * 0.3);
      final aire = (w - columnas * vw) / (columnas + 1);
      for (var j = 0; j < pisos; j++) {
        for (var i = 0; i < columnas; i++) {
          final v = _VentanaCasa(
            Rect.fromLTWH(c.caja.left + aire + i * (vw + aire), c.caja.top + 9 + j * (vh + 8), vw, vh),
            r.nextDouble(),
          );
          c.ventanas.add(v);
          todas.add(v);
        }
      }
    }
    todas.sort((a, b) => a.orden.compareTo(b.orden));
    for (final (i, v) in todas.indexed) {
      v.orden = i / todas.length;
    }
    return _memoria[llave] = casas;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final p = Paint();
    for (final c in _trazar(size, semilla)) {
      var muro = c.pintura.muro(Brightness.light);
      var remate = c.pintura.zoclo(Brightness.light);
      if (noche) {
        muro = Color.lerp(muro, AppPalette.noche, 0.50)!;
        remate = Color.lerp(remate, AppPalette.noche, 0.48)!;
      }
      canvas
        ..drawRect(c.caja.inflate(0.3), p..color = muro)
        ..drawRect(Rect.fromLTWH(c.caja.left - 0.3, c.caja.top, c.caja.width + 0.6, 3), p..color = remate);
      for (final v in c.ventanas) {
        final prendida = v.orden < progreso;
        canvas.drawRect(
          v.caja,
          p..color = prendida ? luz : (noche ? AppPalette.vidrioNoche : AppPalette.tinta.withValues(alpha: 0.55)),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PintorCerro old) =>
      old.progreso != progreso || old.semilla != semilla || old.noche != noche || old.luz != luz;
}

/// Sol o luna que se mueve con la hora: sale por la izquierda a las 6 y se
/// mete por la derecha a las 19; de noche la luna hace lo mismo.
class Astro extends StatelessWidget {
  const Astro({super.key, this.tam = 62, this.hora});

  final double tam;
  final DateTime? hora;

  /// Posición en el cielo (0 = izquierda, 1 = derecha) para una hora.
  static double posicion(DateTime t) {
    final h = t.hour + t.minute / 60;
    final dia = h >= 6 && h < 19;
    final x = dia ? (h - 6) / 13 : ((h < 6 ? h + 24 : h) - 19) / 11;
    return x.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final x = posicion(hora ?? DateTime.now());
    // Arco: más alto a la mitad del recorrido.
    final y = 1 - math.sin(x * math.pi);
    return IgnorePointer(
      child: Align(
        alignment: Alignment(-0.84 + x * 1.68, -0.6 + y * 0.9),
        child: Container(
          width: tam,
          height: tam,
          decoration: BoxDecoration(color: k.astro, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

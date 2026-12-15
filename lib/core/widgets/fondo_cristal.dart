import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/cristal_theme.dart';
import 'animaciones.dart';

/// Fondo de las pantallas principales: degradado suave, manchas de luz de
/// color que se mueven muy despacio y unos paneles de vidrio dibujados, para
/// que las tarjetas translúcidas tengan algo que desenfocar.
///
/// Las manchas son degradados radiales (no ImageFilter.blur), así el fondo
/// se puede animar sin gastar batería. Si el teléfono tiene "quitar
/// animaciones", se queda quieto.
class FondoCristal extends StatefulWidget {
  const FondoCristal({super.key, required this.child});
  final Widget child;

  @override
  State<FondoCristal> createState() => _FondoCristalState();
}

class _FondoCristalState extends State<FondoCristal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ciclo =
      AnimationController(vsync: this, duration: const Duration(seconds: 40));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AnimacionesContinuas.en(context)) {
      _ciclo.stop();
    } else if (!_ciclo.isAnimating) {
      _ciclo.repeat();
    }
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: k.fondo,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _Luces(_ciclo, k.manchas, k.brillo, oscuro),
              ),
            ),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _Luces extends CustomPainter {
  _Luces(this.t, this.colores, this.brillo, this.oscuro) : super(repaint: t);

  final Animation<double> t;
  final List<Color> colores;
  final Color brillo;
  final bool oscuro;

  @override
  void paint(Canvas canvas, Size s) {
    final a = t.value * 2 * math.pi;
    void luz(Color color, double cx, double cy, double radio) {
      final centro = Offset(cx * s.width, cy * s.height);
      final r = radio * math.max(s.width, 360);
      canvas.drawCircle(
        centro,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(Rect.fromCircle(center: centro, radius: r)),
      );
    }

    // Tres luces que dan vueltas lentas en órbitas distintas.
    luz(colores[0], 0.05 + 0.08 * math.cos(a), 0.02 + 0.05 * math.sin(a), 0.85);
    luz(colores[1], 0.98 + 0.07 * math.sin(a + 1), 0.36 + 0.06 * math.cos(a + 1), 0.75);
    luz(colores[2], 0.25 + 0.09 * math.cos(a + 2.4), 1.0 + 0.04 * math.sin(a + 2.4), 0.8);

    // Paneles de vidrio inclinados, apenas visibles.
    final panel = Paint()
      ..color = brillo.withValues(alpha: oscuro ? 0.05 : 0.22)
      ..style = PaintingStyle.fill;
    final canto = Paint()
      ..color = brillo.withValues(alpha: oscuro ? 0.10 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final desliz = 10 * math.sin(a);
    canvas.save();
    canvas.translate(s.width * 0.72 + desliz, s.height * 0.12);
    canvas.rotate(-0.35);
    for (final (x, y, w, h) in const [
      (0.0, 0.0, 120.0, 200.0),
      (70.0, 150.0, 90.0, 150.0),
    ]) {
      final rr = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), const Radius.circular(22));
      canvas.drawRRect(rr, panel);
      canvas.drawRRect(rr, canto);
    }
    canvas.restore();
    canvas.save();
    canvas.translate(-30 - desliz, s.height * 0.62);
    canvas.rotate(0.3);
    final rr = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 110, 170), const Radius.circular(22));
    canvas.drawRRect(rr, panel);
    canvas.drawRRect(rr, canto);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Luces old) =>
      old.colores != colores || old.brillo != brillo || old.oscuro != oscuro;
}

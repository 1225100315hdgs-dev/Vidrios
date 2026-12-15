import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cristal_theme.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';

/// "Foto" dibujada del vidrio según su tipo: claro con reflejos, templado
/// con marca de sello, laminado en capas, espejo con degradado metálico,
/// esmerilado con grano. No requiere imágenes (ni Cloud Storage).
class MuestraVidrio extends StatelessWidget {
  const MuestraVidrio({super.key, required this.material, this.radio = 18, this.hero = true});

  final MaterialCatalogo material;
  final double radio;
  final bool hero;

  static String heroTag(String id) => 'muestra_$id';

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final base = k.muestras[TipoVisual.tono(material)] ?? c.primaryContainer;
    final dibujo = ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: CustomPaint(
        painter: _PintorVidrio(
          tipo: TipoVisual.de(material),
          base: base,
          brillo: k.brillo,
          borde: k.bordeVidrio,
          fondo: c.surfaceContainerHighest,
          tinta: c.onSurfaceVariant,
        ),
        child: const SizedBox.expand(),
      ),
    );
    return hero ? Hero(tag: heroTag(material.id), child: dibujo) : dibujo;
  }
}

class _PintorVidrio extends CustomPainter {
  _PintorVidrio({
    required this.tipo,
    required this.base,
    required this.brillo,
    required this.borde,
    required this.fondo,
    required this.tinta,
  });

  final TipoVisual tipo;
  final Color base;
  final Color brillo;
  final Color borde;
  final Color fondo;
  final Color tinta;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(r, Paint()..color = fondo);
    final espejo = tipo == TipoVisual.espejo;
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: espejo
              ? [base, Color.lerp(base, fondo, 0.55)!, base, Color.lerp(base, tinta, 0.25)!]
              : [base.withValues(alpha: 0.95), base.withValues(alpha: 0.55)],
        ).createShader(r),
    );

    switch (tipo) {
      case TipoVisual.laminado:
        // Dos láminas desfasadas.
        final capa = Paint()..color = brillo.withValues(alpha: 0.35);
        canvas.drawRect(Rect.fromLTWH(s.width * 0.1, s.height * 0.12, s.width * 0.8, s.height * 0.76), capa);
        canvas.drawRect(
            Rect.fromLTWH(s.width * 0.16, s.height * 0.18, s.width * 0.8, s.height * 0.76),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = borde);
      case TipoVisual.esmerilado:
        final rnd = math.Random(7);
        final grano = Paint()..color = brillo.withValues(alpha: 0.5);
        for (var i = 0; i < 260; i++) {
          canvas.drawCircle(
              Offset(rnd.nextDouble() * s.width, rnd.nextDouble() * s.height), 0.9, grano);
        }
      case TipoVisual.templado:
        // Sello de templado en la esquina.
        final sello = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = tinta.withValues(alpha: 0.45);
        canvas.drawCircle(Offset(s.width * 0.82, s.height * 0.8), s.shortestSide * 0.09, sello);
        canvas.drawCircle(Offset(s.width * 0.82, s.height * 0.8), s.shortestSide * 0.05, sello);
      case TipoVisual.reflectivo:
        canvas.drawRect(
            Rect.fromLTWH(0, 0, s.width, s.height * 0.45),
            Paint()..color = brillo.withValues(alpha: 0.45));
      case TipoVisual.claro:
      case TipoVisual.tintado:
      case TipoVisual.espejo:
      case TipoVisual.otro:
        break;
    }

    // Reflejos diagonales (todos menos esmerilado, que es opaco).
    if (tipo != TipoVisual.esmerilado) {
      final reflejo = Paint()
        ..color = brillo.withValues(alpha: espejo ? 0.7 : 0.6)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(s.width * 0.18, s.height * 0.62), Offset(s.width * 0.5, s.height * 0.16),
          reflejo..strokeWidth = s.shortestSide * 0.07);
      canvas.drawLine(Offset(s.width * 0.34, s.height * 0.72), Offset(s.width * 0.64, s.height * 0.3),
          reflejo..strokeWidth = s.shortestSide * 0.035);
    }
    canvas.drawRect(
        r.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = borde);
  }

  @override
  bool shouldRepaint(_PintorVidrio o) =>
      o.tipo != tipo || o.base != base || o.brillo != brillo || o.fondo != fondo;
}

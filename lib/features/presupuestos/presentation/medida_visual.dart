import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/dinero.dart';

/// Calculadora visual: dibuja la pieza a escala (el rectángulo cambia con el
/// ancho y alto capturados), con cotas y los m².
class MedidaVisual extends StatelessWidget {
  const MedidaVisual({
    super.key,
    required this.anchoCm,
    required this.altoCm,
    this.cantidad = 1,
    this.maximoCm = 400,
  });

  final double? anchoCm;
  final double? altoCm;
  final int cantidad;
  final double maximoCm;

  /// m² de una pieza (null si las medidas no son válidas).
  static double? areaM2(double? ancho, double? alto) =>
      (ancho == null || alto == null || ancho <= 0 || alto <= 0)
          ? null
          : ancho * alto / 10000;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final k = CristalTheme.of(context);
    final area = areaM2(anchoCm, altoCm);
    final excede = (anchoCm ?? 0) > maximoCm || (altoCm ?? 0) > maximoCm;
    return Semantics(
      label: area == null
          ? 'Escribe ancho y alto para ver la pieza'
          : 'Pieza de ${Numero.medida(anchoCm!)} por ${Numero.medida(altoCm!)} '
              'centímetros, ${Numero.area(area)}',
      child: AspectRatio(
        aspectRatio: 1.6,
        child: LayoutBuilder(builder: (context, caja) {
          // Escala: la medida mayor ocupa el 70 % del espacio disponible.
          const margen = 34.0;
          final w = caja.maxWidth - margen * 2;
          final h = caja.maxHeight - margen * 2;
          var pw = w * 0.5;
          var ph = h * 0.5;
          if (area != null) {
            final escala = (w / anchoCm!).clamp(0.0, h / altoCm!) * 0.95;
            pw = (anchoCm! * escala).clamp(18.0, w).toDouble();
            ph = (altoCm! * escala).clamp(18.0, h).toDouble();
          }
          return Stack(children: [
            Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                width: pw,
                height: ph,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: excede
                        ? [k.peligro.fondo, k.peligro.fondo]
                        : [k.manchas[0], k.manchas[1]],
                  ),
                  border: Border.all(
                      color: excede ? k.peligro.contenido : c.primary, width: 2),
                ),
                child: CustomPaint(painter: _Reflejo(k.brillo)),
              ),
            ),
            // Cota del ancho (arriba) y del alto (izquierda).
            Positioned(
              top: 4,
              left: 0,
              right: 0,
              child: Center(
                child: Text(anchoCm == null ? 'Ancho' : '${Numero.medida(anchoCm!)} cm',
                    style: t.labelMedium?.copyWith(color: c.primary)),
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Center(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Text(altoCm == null ? 'Alto' : '${Numero.medida(altoCm!)} cm',
                      style: t.labelMedium?.copyWith(color: c.primary)),
                ),
              ),
            ),
            Positioned(
              right: 4,
              bottom: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: c.inverseSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  area == null
                      ? '— m²'
                      : cantidad > 1
                          ? '${Numero.area(area)} × $cantidad = ${Numero.area(area * cantidad)}'
                          : Numero.area(area),
                  key: const Key('medida_visual_area'),
                  style: t.labelMedium?.copyWith(color: c.onInverseSurface),
                ),
              ),
            ),
            if (excede)
              Positioned(
                left: 28,
                bottom: 2,
                child: Text('Excede ${Numero.corto(maximoCm)} cm',
                    style: t.labelSmall?.copyWith(color: k.peligro.contenido)),
              ),
          ]);
        }),
      ),
    );
  }
}

class _Reflejo extends CustomPainter {
  _Reflejo(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s.shortestSide * 0.06;
    canvas.drawLine(Offset(s.width * 0.2, s.height * 0.7), Offset(s.width * 0.5, s.height * 0.2), p);
    canvas.drawLine(Offset(s.width * 0.35, s.height * 0.8),
        Offset(s.width * 0.62, s.height * 0.35), p..strokeWidth = s.shortestSide * 0.03);
  }

  @override
  bool shouldRepaint(_Reflejo o) => o.color != color;
}

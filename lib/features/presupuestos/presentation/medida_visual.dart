import 'package:material_ui/material_ui.dart';

import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/pieza.dart';
import '../domain/presupuesto.dart';
import 'tarjeta_cotizacion.dart';

/// Calculadora visual: la pieza a escala (cambia con el ancho y el alto que se
/// escriben), con sus cotas como en un plano y los m².
class MedidaVisual extends StatelessWidget {
  const MedidaVisual({
    super.key,
    required this.anchoCm,
    required this.altoCm,
    this.cantidad = 1,
    this.maximoCm = 400,
    this.tipo = TipoTrabajo.ventanas,
  });

  final double? anchoCm;
  final double? altoCm;
  final int cantidad;
  final double maximoCm;
  final TipoTrabajo tipo;

  /// m² de una pieza (null si las medidas no son válidas).
  static double? areaM2(double? ancho, double? alto) =>
      (ancho == null || alto == null || ancho <= 0 || alto <= 0) ? null : ancho * alto / 10000;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final area = areaM2(anchoCm, altoCm);
    final excede = (anchoCm ?? 0) > maximoCm || (altoCm ?? 0) > maximoCm;
    final tinta = excede ? k.peligro.contenido : k.tinta;
    final medida = t.titleSmall?.copyWith(color: area == null ? k.tenue : tinta);
    return Semantics(
      label: area == null
          ? 'Escribe ancho y alto para ver la pieza'
          : 'Pieza de ${Numero.medida(anchoCm!)} por ${Numero.medida(altoCm!)} '
                'centímetros, ${Numero.area(area)}',
      child: AspectRatio(
        aspectRatio: 1.42,
        child: LayoutBuilder(
          builder: (context, caja) {
            const izq = 62.0, arriba = 42.0, der = 46.0, abajo = 48.0;
            final w = caja.maxWidth - izq - der, h = caja.maxHeight - arriba - abajo;
            var pw = w * 0.62, ph = h * 0.8;
            if (area != null) {
              final v = Piezas3D.vista(PiezasCotizacion.vano(anchoCm!, altoCm!, tipo));
              final escala = (w / v.ancho).clamp(0.0, h / v.alto);
              pw = (v.ancho * escala).clamp(16.0, w).toDouble();
              ph = (v.alto * escala).clamp(16.0, h).toDouble();
            }
            final x = izq + (w - pw) / 2, y = arriba + (h - ph);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  left: x,
                  top: y,
                  width: pw,
                  height: ph,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    // Sin medidas todavía, la pieza apenas se insinúa.
                    opacity: area == null ? 0.42 : 1,
                    child: PiezaAjustada(
                      PiezasCotizacion.vano(anchoCm ?? 120, altoCm ?? 100, tipo),
                      luz: excede ? k.peligro.canto : k.vidrio,
                    ),
                  ),
                ),
                // Cotas: ancho arriba y alto a la izquierda.
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: PintorCotas(Rect.fromLTWH(x, y, pw, ph), excede ? tinta : k.contexto)),
                  ),
                ),
                Positioned(
                  left: x - 60,
                  width: pw + 120,
                  top: y - 36,
                  child: Center(
                    child: Text(anchoCm == null ? 'Ancho' : '${Numero.medida(anchoCm!)} cm', style: medida),
                  ),
                ),
                Positioned(
                  left: x - 40,
                  top: y - 60,
                  height: ph + 120,
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Text(altoCm == null ? 'Alto' : '${Numero.medida(altoCm!)} cm', style: medida),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  bottom: 0,
                  child: Text(
                    area == null
                        ? '— m²'
                        : cantidad > 1
                        ? '${Numero.area(area)} × $cantidad = ${Numero.area(area * cantidad)}'
                        : Numero.area(area),
                    key: const Key('medida_visual_area'),
                    style: t.titleMedium?.copyWith(color: tinta),
                  ),
                ),
                if (excede)
                  Positioned(
                    left: 4,
                    bottom: 1,
                    child: Text(
                      'Excede ${Numero.corto(maximoCm)} cm',
                      style: t.titleSmall?.copyWith(color: k.peligro.contenido),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Líneas de cota de un plano: una arriba y otra a la izquierda de la pieza,
/// con sus topes.
class PintorCotas extends CustomPainter {
  const PintorCotas(this.pieza, this.color, {this.separacion = 11});
  final Rect pieza;
  final Color color;
  final double separacion;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    final y = pieza.top - separacion, x = pieza.left - separacion;
    canvas
      ..drawLine(Offset(pieza.left, y), Offset(pieza.right, y), p)
      ..drawLine(Offset(pieza.left, y - 4), Offset(pieza.left, y + 4), p)
      ..drawLine(Offset(pieza.right, y - 4), Offset(pieza.right, y + 4), p)
      ..drawLine(Offset(x, pieza.top), Offset(x, pieza.bottom), p)
      ..drawLine(Offset(x - 4, pieza.top), Offset(x + 4, pieza.top), p)
      ..drawLine(Offset(x - 4, pieza.bottom), Offset(x + 4, pieza.bottom), p);
  }

  @override
  bool shouldRepaint(PintorCotas old) => old.pieza != pieza || old.color != color;
}

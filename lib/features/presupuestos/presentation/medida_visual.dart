import 'package:material_ui/material_ui.dart';

import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/fachada.dart';
import '../domain/presupuesto.dart';
import 'casa_cotizacion.dart';

/// Calculadora visual: la pieza a escala en su pared (cambia con el ancho y
/// alto capturados), con sus cotas como en un plano y los m².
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
    final k = FachadaTheme.of(context);
    final area = areaM2(anchoCm, altoCm);
    final excede = (anchoCm ?? 0) > maximoCm || (altoCm ?? 0) > maximoCm;
    final tinta = excede ? k.peligro.contenido : k.sobreCielo;
    final medida = t.titleMedium?.copyWith(color: tinta);
    return Semantics(
      label: area == null
          ? 'Escribe ancho y alto para ver la pieza'
          : 'Pieza de ${Numero.medida(anchoCm!)} por ${Numero.medida(altoCm!)} '
                'centímetros, ${Numero.area(area)}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: ColoredBox(
          color: excede ? k.peligro.fondo : k.cielo,
          child: AspectRatio(
            aspectRatio: 1.45,
            child: LayoutBuilder(
              builder: (context, caja) {
                const izq = 52.0, arriba = 46.0, der = 22.0, abajo = 52.0;
                final w = caja.maxWidth - izq - der, h = caja.maxHeight - arriba - abajo;
                var pw = w * 0.62, ph = h * 0.8;
                if (area != null) {
                  final escala = (w / anchoCm!).clamp(0.0, h / altoCm!);
                  pw = (anchoCm! * escala).clamp(16.0, w).toDouble();
                  ph = (altoCm! * escala).clamp(16.0, h).toDouble();
                }
                final x = izq + (w - pw) / 2, y = arriba + (h - ph);
                return Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      left: x,
                      top: y,
                      width: pw,
                      height: ph,
                      child: Ventanas(
                        vanos: [CasaCotizacion.vano(anchoCm ?? 120, altoCm ?? 100, tipo)],
                        estado: area == null
                            ? LuzVentana.trazo
                            : excede
                            ? LuzVentana.cerrada
                            : LuzVentana.encendida,
                        marco: tinta,
                        grosor: 5,
                      ),
                    ),
                    // Cotas: ancho arriba y alto a la izquierda.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: PintorCotas(Rect.fromLTWH(x, y, pw, ph), tinta)),
                      ),
                    ),
                    Positioned(
                      left: x - 60,
                      width: pw + 120,
                      top: y - 38,
                      child: Center(
                        child: Text(anchoCm == null ? 'Ancho' : '${Numero.medida(anchoCm!)} cm', style: medida),
                      ),
                    ),
                    Positioned(
                      left: x - 42,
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
                      right: 18,
                      bottom: 13,
                      child: Text(
                        area == null
                            ? '— m²'
                            : cantidad > 1
                            ? '${Numero.area(area)} × $cantidad = ${Numero.area(area * cantidad)}'
                            : Numero.area(area),
                        key: const Key('medida_visual_area'),
                        style: t.titleLarge?.copyWith(color: tinta),
                      ),
                    ),
                    if (excede)
                      Positioned(
                        left: 18,
                        bottom: 15,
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
      ..strokeWidth = 1.8;
    final y = pieza.top - separacion, x = pieza.left - separacion;
    canvas
      ..drawLine(Offset(pieza.left, y), Offset(pieza.right, y), p)
      ..drawLine(Offset(pieza.left, y - 5), Offset(pieza.left, y + 5), p)
      ..drawLine(Offset(pieza.right, y - 5), Offset(pieza.right, y + 5), p)
      ..drawLine(Offset(x, pieza.top), Offset(x, pieza.bottom), p)
      ..drawLine(Offset(x - 5, pieza.top), Offset(x + 5, pieza.top), p)
      ..drawLine(Offset(x - 5, pieza.bottom), Offset(x + 5, pieza.bottom), p);
  }

  @override
  bool shouldRepaint(PintorCotas old) => old.pieza != pieza || old.color != color;
}

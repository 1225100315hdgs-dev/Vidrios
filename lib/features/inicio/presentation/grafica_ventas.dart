import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';

/// Ventas por mes como edificios de la misma calle: la altura es lo vendido.
/// El mes actual tiene la luz prendida; al tocar otro se enciende ese y se ve
/// su cantidad.
class GraficaVentas extends StatefulWidget {
  const GraficaVentas({super.key, required this.serie});

  final List<({String etiqueta, int centavos})> serie;

  @override
  State<GraficaVentas> createState() => _GraficaVentasState();
}

class _GraficaVentasState extends State<GraficaVentas> {
  int? _elegido;

  @override
  Widget build(BuildContext context) {
    final serie = widget.serie;
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final fuerte = FachadaTheme.serie(context);
    final suave = FachadaTheme.serieSuave(context);
    final maximo = serie.fold<int>(0, (m, e) => math.max(m, e.centavos));
    if (maximo == 0) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Aún no hay ventas registradas en estos meses.',
          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
        ),
      );
    }
    final i = (_elegido ?? serie.length - 1).clamp(0, serie.length - 1);
    return Semantics(
      label:
          'Gráfica de ventas: ${[for (final e in serie) '${e.etiqueta} ${Dinero.formatear(e.centavos)}'].join(', ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Dinero.formatear(serie[i].centavos), style: t.headlineLarge),
          Text(
            'Vendido en ${serie[i].etiqueta.toLowerCase()}',
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = 0; j < serie.length; j++)
                  Expanded(
                    child: GestureDetector(
                      key: Key('venta_mes_$j'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _elegido = j),
                      child: Padding(
                        padding: EdgeInsets.only(left: j == 0 ? 0 : 3, right: j == serie.length - 1 ? 0 : 3),
                        child: Column(
                          children: [
                            Expanded(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: serie[j].centavos / maximo),
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeOutCubic,
                                builder: (_, v, _) => CustomPaint(
                                  size: Size.infinite,
                                  painter: _Edificio(
                                    alto: v,
                                    muro: j == i ? fuerte : suave,
                                    remate: Color.lerp(j == i ? fuerte : suave, AppPalette.tinta, 0.4)!,
                                    ventana: j == i ? k.luz : c.surface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              serie[j].etiqueta,
                              maxLines: 1,
                              style: t.labelMedium?.copyWith(
                                color: j == i ? c.onSurface : c.onSurfaceVariant,
                                fontWeight: j == i ? FontWeight.w800 : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Edificio extends CustomPainter {
  const _Edificio({required this.alto, required this.muro, required this.remate, required this.ventana});

  /// De 0 a 1.
  final double alto;
  final Color muro;
  final Color remate;
  final Color ventana;

  @override
  void paint(Canvas canvas, Size s) {
    // En cero queda el terreno: una línea, para que el mes no desaparezca.
    final h = math.max(4.0, s.height * alto);
    final caja = Rect.fromLTWH(0, s.height - h, s.width, h);
    final p = Paint()..color = muro;
    canvas.drawRRect(
      RRect.fromRectAndCorners(caja, topLeft: const Radius.circular(6), topRight: const Radius.circular(6)),
      p,
    );
    if (h < 26) return;
    canvas
      ..drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, caja.top, s.width, 5),
          topLeft: const Radius.circular(6),
          topRight: const Radius.circular(6),
        ),
        p..color = remate,
      )
      ..save()
      ..clipRect(caja);
    // Ventanas en cuadrícula fija: todas del mismo tamaño en los seis meses.
    const columnas = 2;
    final vw = s.width * 0.20, vh = vw * 1.25;
    final aire = (s.width - columnas * vw) / (columnas + 1);
    p.color = ventana;
    for (var y = caja.top + 15; y + vh < s.height - 6; y += vh + 9) {
      for (var i = 0; i < columnas; i++) {
        canvas.drawRect(Rect.fromLTWH(aire + i * (vw + aire), y, vw, vh), p);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Edificio old) =>
      old.alto != alto || old.muro != muro || old.remate != remate || old.ventana != ventana;
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../domain/reportes.dart';

/// Cotizado y aprobado por mes. Cada mes es un edificio: su altura es lo que
/// se cotizó y los pisos llenos, desde abajo, lo que se aprobó. Una sola
/// escala; al tocar un mes se leen sus dos cantidades arriba.
class GraficaMeses extends StatefulWidget {
  const GraficaMeses(this.meses, {super.key});

  final List<(String mes, int cotizado, int aprobado)> meses;

  @override
  State<GraficaMeses> createState() => _GraficaMesesState();
}

class _GraficaMesesState extends State<GraficaMeses> {
  int? _elegido;

  @override
  void didUpdateWidget(GraficaMeses old) {
    super.didUpdateWidget(old);
    if (old.meses.length != widget.meses.length) _elegido = null;
  }

  @override
  Widget build(BuildContext context) {
    final meses = widget.meses;
    final c = Theme.of(context).colorScheme;
    final lleno = FachadaTheme.serie(context);
    final apagado = FachadaTheme.serieSuave(context);
    final t = Theme.of(context).textTheme;
    final maximo = meses.fold<int>(0, (m, e) => math.max(m, e.$2));
    if (maximo == 0) {
      return Text('Sin datos en el periodo.', style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant));
    }
    // Arranca en el último mes con movimiento.
    final ultimo = meses.lastIndexWhere((m) => m.$2 > 0);
    final i = (_elegido ?? ultimo).clamp(0, meses.length - 1);

    Widget cantidad(Color color, String etiqueta, int centavos) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(width: 8),
              Text(etiqueta, style: t.labelLarge),
            ],
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(Dinero.formatear(centavos), style: t.headlineMedium),
          ),
        ],
      ),
    );

    return Semantics(
      label:
          'Gráfica por mes: ${[for (final m in meses) '${Reporte.etiquetaMes(m.$1)} cotizado ${Dinero.formatear(m.$2)}, aprobado ${Dinero.formatear(m.$3)}'].join('; ')}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(Reporte.etiquetaMes(meses[i].$1), style: t.titleMedium?.copyWith(color: c.onSurfaceVariant)),
          const SizedBox(height: 6),
          Row(
            children: [
              cantidad(apagado, 'Cotizado', meses[i].$2),
              const SizedBox(width: 16),
              cantidad(lleno, 'Aprobado', meses[i].$3),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (j, m) in meses.indexed)
                  Expanded(
                    child: GestureDetector(
                      key: Key('reporte_mes_$j'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _elegido = j),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: meses.length > 6 ? 1.5 : 3),
                        child: Column(
                          children: [
                            Expanded(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: 1),
                                duration: const Duration(milliseconds: 600),
                                curve: Curves.easeOutCubic,
                                builder: (_, v, _) => CustomPaint(
                                  size: Size.infinite,
                                  painter: _EdificioMes(
                                    cotizado: v * m.$2 / maximo,
                                    aprobado: v * m.$3 / maximo,
                                    apagado: apagado,
                                    lleno: lleno,
                                    corte: c.surface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                // Con muchos meses basta el nombre corto.
                                meses.length > 6
                                    ? Reporte.etiquetaMes(m.$1).split(' ').first
                                    : Reporte.etiquetaMes(m.$1),
                                style: t.labelMedium?.copyWith(
                                  color: j == i ? c.onSurface : c.onSurfaceVariant,
                                  fontWeight: j == i ? FontWeight.w800 : FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            // Marca del mes elegido.
                            Container(
                              height: 4,
                              decoration: BoxDecoration(
                                color: j == i ? c.onSurface : c.onSurface.withValues(alpha: 0),
                                borderRadius: BorderRadius.circular(2),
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

class _EdificioMes extends CustomPainter {
  const _EdificioMes({
    required this.cotizado,
    required this.aprobado,
    required this.apagado,
    required this.lleno,
    required this.corte,
  });

  /// De 0 a 1, los dos en la misma escala.
  final double cotizado;
  final double aprobado;
  final Color apagado;
  final Color lleno;
  final Color corte;

  @override
  void paint(Canvas canvas, Size s) {
    const r = Radius.circular(6);
    final alto = math.max(4.0, s.height * cotizado);
    canvas.drawRRect(
      RRect.fromRectAndCorners(Rect.fromLTWH(0, s.height - alto, s.width, alto), topLeft: r, topRight: r),
      Paint()..color = apagado,
    );
    final hecho = s.height * aprobado;
    if (hecho <= 0) return;
    final igual = hecho >= alto - 0.5;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(0, s.height - hecho, s.width, hecho),
        topLeft: igual ? r : Radius.zero,
        topRight: igual ? r : Radius.zero,
      ),
      Paint()..color = lleno,
    );
    // Separación entre lo aprobado y lo que falta.
    if (!igual) canvas.drawRect(Rect.fromLTWH(0, s.height - hecho - 2, s.width, 2), Paint()..color = corte);
  }

  @override
  bool shouldRepaint(_EdificioMes old) =>
      old.cotizado != cotizado || old.aprobado != aprobado || old.apagado != apagado || old.lleno != lleno;
}

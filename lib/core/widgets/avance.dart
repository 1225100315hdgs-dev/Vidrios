import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';
import 'espacios.dart';

/// Avance de 0 a 1: la orilla de un vidrio que se va llenando. De noche se
/// enciende.
class Avance extends StatelessWidget {
  const Avance({super.key, required this.valor, this.color, this.alto = 5});

  final double valor;

  /// Si no se da, el color del vidrio.
  final Color? color;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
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
            painter: _PintorAvance(valor: x, color: color ?? k.vidrio, base: k.marcado, noche: k.noche),
          ),
        ),
      ),
    );
  }
}

class _PintorAvance extends CustomPainter {
  const _PintorAvance({required this.valor, required this.color, required this.base, required this.noche});
  final double valor;
  final Color color;
  final Color base;
  final bool noche;

  @override
  void paint(Canvas canvas, Size s) {
    final radio = Radius.circular(s.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, radio), Paint()..color = base);
    if (valor <= 0) return;
    final ancho = (s.width * valor).clamp(s.height, s.width);
    final lleno = RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, ancho, s.height), radio);
    if (noche) {
      canvas.drawRRect(
        lleno.inflate(1.5),
        Paint()
          ..color = color.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawRRect(lleno, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PintorAvance o) => o.valor != valor || o.color != color || o.base != base || o.noche != noche;
}

/// Punto de color junto a un estado. De noche brilla.
class PuntoEstado extends StatelessWidget {
  const PuntoEstado(this.color, {super.key, this.tam = 8});

  final Color color;
  final double tam;

  @override
  Widget build(BuildContext context) => Container(
    width: tam,
    height: tam,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      boxShadow: Showroom.of(context).noche ? [BoxShadow(color: color.withValues(alpha: 0.75), blurRadius: tam)] : null,
    ),
  );
}

/// Estado en una palabra: el punto con su color y el texto en tinta.
class EtiquetaEstado extends StatelessWidget {
  const EtiquetaEstado(this.texto, {super.key, required this.color, this.estilo});

  final String texto;
  final Color color;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PuntoEstado(color),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: estilo ?? t.bodySmall?.copyWith(fontWeight: FontWeight.w500, height: 1.2),
          ),
        ),
      ],
    );
  }
}

/// Un paso de un recorrido: su nombre y, si ya pasó, cuándo.
typedef Paso = ({String texto, String? cuando, Key? llave});

/// Los pasos de un recorrido en una fila: un punto por paso (lleno si ya
/// pasó) y su nombre debajo. Va dentro de una hoja cuyo canto muestra lo
/// mismo.
class FilaPasos extends StatelessWidget {
  const FilaPasos({super.key, required this.pasos, required this.actual, required this.color});

  final List<Paso> pasos;

  /// Índice del paso en que va.
  final int actual;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    // En pantallas angostas todas las palabras se hacen chicas parejo.
    final angosto = MediaQuery.sizeOf(context).width / Espacios.escala(context) < 350;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, p) in pasos.indexed)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 12,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: i <= actual
                          ? PuntoEstado(color, tam: i == actual ? 11 : 7)
                          : Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(color: k.marcado, shape: BoxShape.circle),
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      p.texto,
                      key: p.llave,
                      maxLines: 1,
                      style: t.labelSmall?.copyWith(
                        fontSize: pasos.length <= 3 ? 13 : (angosto ? 9.5 : 11.5),
                        color: i <= actual ? k.tinta : k.tenue,
                        fontWeight: i == actual ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (p.cuando != null && i <= actual)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        p.cuando!,
                        maxLines: 1,
                        style: t.labelSmall?.copyWith(
                          color: k.tenue,
                          fontSize: pasos.length <= 3 ? 11.5 : (angosto ? 9 : 10.5),
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

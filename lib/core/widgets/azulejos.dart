import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import 'animaciones.dart';
import 'espacios.dart';

/// Un azulejo: cuadro de color con cuartos de círculo en las esquinas. Al
/// juntarse varios, los cuartos forman círculos, como en un panel de talavera.
class Azulejo extends StatelessWidget {
  const Azulejo({
    super.key,
    required this.icono,
    required this.texto,
    required this.pintura,
    required this.onTap,
    this.detalle,
    this.grande = false,
    this.lineasDetalle = 2,
  });

  final IconData icono;
  final String texto;
  final Pintura pintura;
  final VoidCallback onTap;

  /// Línea de apoyo (solo en los grandes).
  final String? detalle;

  /// Grande: ícono arriba, texto abajo a la izquierda (menús de 2 columnas).
  final bool grande;
  final int lineasDetalle;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final muro = pintura.muro(b), tinta = pintura.tinta(b);
    final contenido = grande
        ? Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icono, color: tinta, size: 30),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TituloEntero(texto, estilo: (t.titleLarge ?? const TextStyle()).copyWith(color: tinta, height: 1)),
                    if (detalle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          detalle!,
                          maxLines: lineasDetalle + (Espacios.escala(context) > 1.15 ? 1 : 0),
                          overflow: TextOverflow.ellipsis,
                          style: t.bodySmall?.copyWith(color: tinta, height: 1.25, fontWeight: FontWeight.w500),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icono, color: tinta, size: 28),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    texto,
                    maxLines: 1,
                    style: t.labelMedium?.copyWith(color: tinta, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          );
    return Semantics(
      button: true,
      label: detalle == null ? texto : '$texto. $detalle',
      excludeSemantics: true,
      child: PressableScale(
        onTap: onTap,
        escala: 0.95,
        child: Material(
          color: muro,
          child: InkWell(
            onTap: onTap,
            child: CustomPaint(painter: PintorAzulejo(Color.lerp(muro, pintura.zoclo(b), 0.24)!), child: contenido),
          ),
        ),
      ),
    );
  }
}

/// Título de hasta dos renglones que nunca parte una palabra: si la más larga
/// no cabe (letra grande en el teléfono), se achica.
class _TituloEntero extends StatelessWidget {
  const _TituloEntero(this.texto, {required this.estilo});
  final String texto;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, caja) {
      final escala = MediaQuery.textScalerOf(context);
      final palabra = texto.split(' ').reduce((a, b) => b.length > a.length ? b : a);
      final medida = TextPainter(
        text: TextSpan(text: palabra, style: estilo),
        textDirection: Directionality.of(context),
        textScaler: escala,
        maxLines: 1,
      )..layout();
      final cabe = medida.width <= caja.maxWidth;
      final ajuste = cabe ? 1.0 : caja.maxWidth / medida.width * 0.99;
      medida.dispose();
      return Text(
        texto,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: cabe ? estilo : estilo.copyWith(fontSize: (estilo.fontSize ?? 24) * ajuste),
      );
    },
  );
}

/// Cuartos de círculo en las cuatro esquinas.
class PintorAzulejo extends CustomPainter {
  const PintorAzulejo(this.color, {this.radio = 0.31});
  final Color color;

  /// Radio del círculo respecto al lado corto.
  final double radio;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()..color = color;
    final r = s.shortestSide * radio;
    canvas
      ..save()
      ..clipRect(Offset.zero & s);
    for (final o in [Offset.zero, Offset(s.width, 0), Offset(0, s.height), Offset(s.width, s.height)]) {
      canvas.drawCircle(o, r, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PintorAzulejo old) => old.color != color || old.radio != radio;
}

/// Panel de azulejos pegados, sin espacio entre ellos.
class PanelAzulejos extends StatelessWidget {
  const PanelAzulejos({
    super.key,
    required this.hijos,
    this.columnas = 4,
    this.proporcion = 1,
    this.radio = 0,
    this.altoMinimo = 0,
  });

  final List<Widget> hijos;
  final int columnas;

  /// Ancho / alto de cada azulejo.
  final double proporcion;

  /// Radio de las esquinas del panel completo.
  final double radio;

  /// Para que en teléfonos angostos el texto quepa completo.
  final double altoMinimo;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radio),
    child: LayoutBuilder(
      builder: (context, caja) {
        final ancho = caja.maxWidth / columnas;
        // Con letra grande los azulejos crecen a lo alto para que el texto
        // quepa completo.
        final alto = math.max(ancho / proporcion, altoMinimo) * (1 + (Espacios.escala(context) - 1) * 0.9);
        final filas = (hijos.length / columnas).ceil();
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var f = 0; f < filas; f++)
              SizedBox(
                height: alto,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = f * columnas; i < (f + 1) * columnas; i++)
                      Expanded(child: i < hijos.length ? hijos[i] : const SizedBox.shrink()),
                  ],
                ),
              ),
          ],
        );
      },
    ),
  );
}

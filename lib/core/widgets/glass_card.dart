import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/cristal_theme.dart';
import 'animaciones.dart';
import 'prisma.dart';

/// Tarjeta de "vidrio": fondo translúcido con desenfoque del contenido de
/// atrás, borde fino semitransparente y un reflejo diagonal sutil.
///
/// [desenfocar] usa BackdropFilter (más costoso): actívalo en tarjetas
/// destacadas; en listas largas basta el relleno translúcido.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radio = AppTheme.radioGrande - 4,
    this.desenfocar = false,
    this.onTap,
    this.degradado,
    this.margen = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radio;
  final bool desenfocar;
  final VoidCallback? onTap;

  /// Si se da, la tarjeta se pinta con este degradado en lugar del vidrio.
  final List<Color>? degradado;
  final EdgeInsetsGeometry margen;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final borde = BorderRadius.circular(radio);
    Widget contenido = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borde,
        color: degradado == null ? k.vidrio : null,
        gradient: degradado == null
            ? null
            : LinearGradient(
                colors: degradado!,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      ),
      child: Stack(
        children: [
          // Reflejo: franja clara en la esquina superior.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: borde,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.center,
                    colors: [k.brillo, k.brillo.withValues(alpha: 0)],
                  ),
                ),
              ),
            ),
          ),
          // Material transparente: las filas (ListTile) e InkWell de adentro
          // pintan su resaltado sobre el vidrio y no debajo de él.
          Padding(
            padding: padding,
            child: Material(type: MaterialType.transparency, child: child),
          ),
          // Borde de cristal: más brillante arriba a la izquierda (donde
          // "pega la luz") y casi invisible abajo a la derecha.
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _BordeVidrio(
                  radio: radio,
                  luz: k.bordeVidrio,
                  oscuro: Theme.of(context).brightness == Brightness.dark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (desenfocar) {
      contenido = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: k.desenfoque, sigmaY: k.desenfoque),
        child: contenido,
      );
    }
    contenido = ClipRRect(borderRadius: borde, child: contenido);
    if (onTap != null) {
      contenido = ReflejoToque(radio: radio, child: contenido);
      contenido = PressableScale(
        onTap: onTap,
        child: Stack(children: [
          contenido,
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(borderRadius: borde, onTap: onTap),
            ),
          ),
        ]),
      );
    }
    return Padding(
      padding: margen,
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: borde, boxShadow: k.sombra),
        child: contenido,
      ),
    );
  }
}

/// Borde fino con degradado, como el canto de un vidrio iluminado.
class _BordeVidrio extends CustomPainter {
  _BordeVidrio({required this.radio, required this.luz, required this.oscuro});

  final double radio;
  final Color luz;
  final bool oscuro;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = RRect.fromRectAndRadius(rect.deflate(0.6), Radius.circular(radio));
    final fuerte = oscuro ? luz.withValues(alpha: 0.35) : Colors.white.withValues(alpha: 0.95);
    final debil = oscuro ? luz.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.25);
    // En oscuro el canto se abre en los colores del prisma (cielo → lavanda);
    // en claro queda blanco, como vidrio con luz de día.
    final colores = oscuro
        ? [
            prismaColores[0].withValues(alpha: 0.55),
            prismaColores[1].withValues(alpha: 0.22),
            debil,
            prismaColores[2].withValues(alpha: 0.28),
          ]
        : [fuerte, debil, debil, fuerte.withValues(alpha: fuerte.a * 0.5)];
    final pincel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colores,
        stops: const [0, 0.3, 0.65, 1],
      ).createShader(rect);
    canvas.drawRRect(rr, pincel);
  }

  @override
  bool shouldRepaint(_BordeVidrio old) =>
      old.radio != radio || old.luz != luz || old.oscuro != oscuro;
}

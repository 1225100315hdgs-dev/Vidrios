import 'package:material_ui/material_ui.dart';

/// Identidad «Prisma» de Vidrín Cotiza: la luz que atraviesa un vidrio y se
/// abre en colores. Se usa en detalles pequeños y repetidos (cantos de las
/// tarjetas, títulos de sección, encabezados, pestaña activa) para que la app
/// se reconozca a simple vista sin cargar las pantallas.

/// Los tres colores de la luz del prisma: cielo, turquesa y lavanda.
const prismaColores = <Color>[Color(0xFF38BDF8), Color(0xFF2DD4BF), Color(0xFFA78BFA)];

/// Degradado del prisma, de izquierda a derecha.
LinearGradient degradadoPrisma({double opacidad = 1, AlignmentGeometry inicio = Alignment.centerLeft,
    AlignmentGeometry fin = Alignment.centerRight}) {
  return LinearGradient(
    begin: inicio,
    end: fin,
    colors: [for (final c in prismaColores) c.withValues(alpha: opacidad)],
  );
}

/// Barrita con el degradado del prisma (acento de títulos y separadores).
class LineaPrisma extends StatelessWidget {
  const LineaPrisma({super.key, this.ancho = 18, this.alto = 3, this.vertical = false});

  final double ancho;
  final double alto;

  /// Si es true, el degradado va de arriba hacia abajo.
  final bool vertical;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(alto > ancho ? ancho : alto),
        gradient: vertical
            ? degradadoPrisma(inicio: Alignment.topCenter, fin: Alignment.bottomCenter)
            : degradadoPrisma(),
      ),
    );
  }
}

/// Haces de luz diagonales, como la refracción de un prisma, para el fondo
/// de los encabezados. Son muy tenues: decoran sin quitar legibilidad.
class PintorPrisma extends CustomPainter {
  const PintorPrisma({this.intensidad = 1});

  /// 1 = normal; 0 = invisible.
  final double intensidad;

  @override
  void paint(Canvas canvas, Size size) {
    if (intensidad <= 0 || size.isEmpty) return;
    final alto = size.height;
    // Tres haces que salen de la esquina superior derecha, cada uno de un color.
    for (var i = 0; i < prismaColores.length; i++) {
      final x0 = size.width * (0.52 + i * 0.12);
      final ancho = size.width * 0.09;
      final haz = Path()
        ..moveTo(x0, 0)
        ..lineTo(x0 + ancho, 0)
        ..lineTo(x0 + ancho - alto * 0.55, alto)
        ..lineTo(x0 - alto * 0.55, alto)
        ..close();
      final pincel = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            prismaColores[i].withValues(alpha: 0.22 * intensidad),
            prismaColores[i].withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size);
      canvas.drawPath(haz, pincel);
    }
  }

  @override
  bool shouldRepaint(PintorPrisma old) => old.intensidad != intensidad;
}

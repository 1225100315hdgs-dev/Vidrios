import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';

/// Logotipo: una V hecha con dos hojas de vidrio que se cruzan abajo. Donde se
/// enciman el vidrio se ve más verde. Se dibuja con código, así se ve nítido a
/// cualquier tamaño.
class LogoApp extends StatelessWidget {
  const LogoApp({super.key, this.tamano = 120});

  final double tamano;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logotipo de Vidrín Cotiza',
    image: true,
    child: SizedBox.square(
      dimension: tamano,
      child: CustomPaint(
        painter: PintorLogo(vidrio: Showroom.of(context).vidrio, noche: Showroom.of(context).noche),
      ),
    ),
  );
}

class PintorLogo extends CustomPainter {
  const PintorLogo({required this.vidrio, required this.noche});

  final Color vidrio;
  final bool noche;

  /// Las dos hojas de la V en un cuadro de 100 × 100: primero la de atrás.
  static const _atras = [Offset(92, 12), Offset(68, 12), Offset(38, 88), Offset(62, 88)];
  static const _frente = [Offset(8, 12), Offset(32, 12), Offset(62, 88), Offset(38, 88)];

  Path _hoja(List<Offset> puntos, double e) {
    // Esquinas apenas redondeadas, como un vidrio con el canto pulido.
    const r = 4.5;
    final p = Path();
    for (var i = 0; i < puntos.length; i++) {
      final a = puntos[(i + puntos.length - 1) % puntos.length], b = puntos[i], c = puntos[(i + 1) % puntos.length];
      final ab = (a - b) / (a - b).distance, cb = (c - b) / (c - b).distance;
      final desde = (b + ab * r) * e, hasta = (b + cb * r) * e, vertice = b * e;
      if (i == 0) {
        p.moveTo(desde.dx, desde.dy);
      } else {
        p.lineTo(desde.dx, desde.dy);
      }
      p.quadraticBezierTo(vertice.dx, vertice.dy, hasta.dx, hasta.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size s) {
    final e = s.shortestSide / 100;
    final linea = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * e
      ..strokeJoin = StrokeJoin.round
      ..color = vidrio;
    for (final (puntos, alfa) in [(_atras, noche ? 0.16 : 0.34), (_frente, noche ? 0.26 : 0.55)]) {
      final hoja = _hoja(puntos, e);
      canvas.drawPath(hoja, Paint()..color = vidrio.withValues(alpha: alfa));
      if (noche) {
        canvas.drawPath(
          hoja,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5 * e
            ..color = vidrio.withValues(alpha: 0.5)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * e),
        );
      }
      canvas.drawPath(hoja, linea);
    }
  }

  @override
  bool shouldRepaint(PintorLogo o) => o.vidrio != vidrio || o.noche != noche;
}

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/showroom.dart';
import 'animaciones.dart';

/// Hoja de vidrio: la tarjeta de la app. Su orilla de abajo (el [canto]) dice
/// el estado con su color y, con [avance], cuánto falta. De noche el canto se
/// enciende.
///
/// Lo que va adentro (campos, chips, botones) toma solo el tono que se ve bien
/// sobre la hoja. Una hoja dentro de otra se vuelve un hueco suave, sin sombra.
class Hoja extends StatelessWidget {
  const Hoja({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radio,
    this.onTap,
    this.color,
    this.canto,
    this.avance = 1,
    this.margen = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? radio;
  final VoidCallback? onTap;

  /// Color propio; si no se da, el de la hoja.
  final Color? color;

  /// Color de la orilla. Sin él, la hoja no tiene estado.
  final Color? canto;

  /// Qué tanto del canto está pintado (0 a 1).
  final double avance;
  final EdgeInsetsGeometry margen;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final k = Showroom.of(context);
    final adentro = k.dentroDeHoja;
    final r = radio ?? (adentro ? AppTheme.radio : AppTheme.radioGrande);
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(r),
      side: k.noche && !adentro && color == null ? BorderSide(color: k.linea) : BorderSide.none,
    );
    Widget contenido = Padding(padding: padding, child: child);
    contenido = Material(
      color: color ?? (adentro ? k.suave : k.hoja),
      shape: forma,
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: AppTheme.enHoja(tema),
        child: onTap == null ? contenido : InkWell(onTap: onTap, child: contenido),
      ),
    );
    if (canto case final color?) {
      contenido = CustomPaint(
        foregroundPainter: PintorCanto(color: color, avance: avance, radio: r, noche: k.noche),
        child: contenido,
      );
    }
    if (!adentro && k.sombraHoja.isNotEmpty) {
      contenido = DecoratedBox(
        decoration: ShapeDecoration(shape: forma, shadows: k.sombraHoja),
        child: contenido,
      );
    }
    if (onTap != null) contenido = PressableScale(onTap: onTap, escala: 0.985, child: contenido);
    return Padding(padding: margen, child: contenido);
  }
}

/// La orilla de la hoja: de día una franja delgada; de noche una línea de luz
/// que ilumina un poco hacia arriba.
class PintorCanto extends CustomPainter {
  const PintorCanto({required this.color, required this.avance, required this.radio, required this.noche});

  final Color color;
  final double avance;
  final double radio;
  final bool noche;

  @override
  void paint(Canvas canvas, Size s) {
    final v = avance.isNaN ? 0.0 : avance.clamp(0.0, 1.0);
    final lleno = s.width * v;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(radio)));
    if (noche) {
      if (lleno > 0) {
        final alto = s.height < 60 ? 14.0 : 26.0;
        final brillo = Rect.fromLTWH(0, s.height - alto, lleno, alto);
        canvas
          ..drawRect(
            brillo,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [color.withValues(alpha: 0.30), color.withValues(alpha: 0.07), color.withValues(alpha: 0)],
                stops: const [0, 0.45, 1],
              ).createShader(brillo),
          )
          ..drawRect(Rect.fromLTWH(0, s.height - 2.4, lleno, 2.4), Paint()..color = color);
      }
    } else {
      const alto = 4.0;
      final base = Rect.fromLTWH(0, s.height - alto, s.width, alto);
      canvas.drawRect(base, Paint()..color = color.withValues(alpha: 0.20));
      if (lleno > 0) {
        final parte = Rect.fromLTWH(0, s.height - alto, lleno, alto);
        canvas.drawRect(
          parte,
          Paint()
            ..shader = LinearGradient(colors: [Color.lerp(color, const Color(0xFFFFFFFF), 0.30)!, color])
                .createShader(parte),
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PintorCanto o) => o.color != color || o.avance != avance || o.radio != radio || o.noche != noche;
}

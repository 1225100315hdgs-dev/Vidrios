import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/acentos.dart';
import '../../../core/widgets/animaciones.dart';

/// Qué está haciendo Vidrín (cambia su cara).
enum EstadoVidrin { reposo, pensando, hablando }

/// Vidrín: el personaje de la IA. Es un pequeño panel de vidrio templado con
/// cara: flota suavemente, parpadea, mira hacia arriba cuando piensa y mueve
/// la boca cuando responde. Dibujado con código (sin imágenes).
class VidrinAvatar extends StatefulWidget {
  const VidrinAvatar({
    super.key,
    this.tamano = 56,
    this.estado = EstadoVidrin.reposo,
    this.flotar = true,
    this.accesorio,
  });

  final double tamano;

  /// Accesorio a dibujar; si es null usa el elegido en el tema (premios).
  final AccesorioVidrin? accesorio;
  final EstadoVidrin estado;

  /// Movimiento suave de arriba abajo.
  final bool flotar;

  @override
  State<VidrinAvatar> createState() => _VidrinAvatarState();
}

class _VidrinAvatarState extends State<VidrinAvatar> with SingleTickerProviderStateMixin {
  // Un solo reloj de 4 s: flotar, parpadear y hablar salen de él.
  late final AnimationController _reloj = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4000),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AnimacionesContinuas.en(context)) {
      _reloj.stop();
    } else if (!_reloj.isAnimating) {
      _reloj.repeat();
    }
  }

  @override
  void dispose() {
    _reloj.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sinAnimar = MediaQuery.disableAnimationsOf(context);
    final accesorio = widget.accesorio ?? PersonalizacionTema.accesorioDe(context);
    return Semantics(
      label: 'Vidrín, asistente de inteligencia artificial',
      image: true,
      child: SizedBox.square(
        dimension: widget.tamano,
        child: AnimatedBuilder(
          animation: _reloj,
          builder: (context, _) {
            final v = sinAnimar ? 0.0 : _reloj.value;
            // Parpadeo breve cerca del final del ciclo.
            final parpado = v > 0.92 && v < 0.98 ? math.sin((v - 0.92) / 0.06 * math.pi) : 0.0;
            final boca = widget.estado == EstadoVidrin.hablando ? (math.sin(v * math.pi * 16) + 1) / 2 : 0.0;
            final flotar = widget.flotar && !sinAnimar ? math.sin(v * math.pi * 2) * widget.tamano * 0.035 : 0.0;
            return Transform.translate(
              offset: Offset(0, flotar),
              child: CustomPaint(
                painter: _VidrinPainter(
                  estado: widget.estado,
                  parpado: parpado,
                  boca: boca,
                  fase: v,
                  accesorio: accesorio,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VidrinPainter extends CustomPainter {
  _VidrinPainter({
    required this.estado,
    required this.parpado,
    required this.boca,
    required this.fase,
    this.accesorio = AccesorioVidrin.ninguno,
  });

  final AccesorioVidrin accesorio;

  final EstadoVidrin estado;
  final double parpado;
  final double boca;
  final double fase;

  static const _azul = Color(0xFF4FC3F7);
  static const _turquesa = Color(0xFF26C6DA);
  static const _ambar = Color(0xFFFFB300);
  static const _tinta = Color(0xFF0B2447);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final cuerpo = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.1, s * 0.08, s * 0.8, s * 0.84),
      Radius.circular(s * 0.22),
    );

    // Sombra suave.
    canvas.drawRRect(
      cuerpo.shift(Offset(0, s * 0.04)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.05),
    );

    // Vidrio: degradado azul cristal → turquesa.
    canvas.drawRRect(
      cuerpo,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_azul, _turquesa],
        ).createShader(cuerpo.outerRect),
    );

    // Reflejo diagonal que recorre el vidrio.
    canvas.save();
    canvas.clipRRect(cuerpo);
    final x = -s + (fase * 3 % 1) * s * 2.4;
    canvas.drawPath(
      Path()
        ..moveTo(x, 0)
        ..lineTo(x + s * 0.22, 0)
        ..lineTo(x + s * 0.22 - s * 0.5, s)
        ..lineTo(x - s * 0.5, s)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.22),
    );
    // Brillo fijo arriba a la izquierda.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.2, s * 0.15, s * 0.28, s * 0.07), Radius.circular(s * 0.04)),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();

    // Borde de vidrio.
    canvas.drawRRect(
      cuerpo,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.035
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    // Ojos: miran arriba cuando piensa.
    final mirada = estado == EstadoVidrin.pensando ? Offset(s * 0.03, -s * 0.05) : Offset.zero;
    final altoOjo = s * 0.13 * (1 - parpado * 0.9);
    for (final cx in [s * 0.37, s * 0.63]) {
      final centro = Offset(cx, s * 0.48) + mirada;
      canvas.drawOval(Rect.fromCenter(center: centro, width: s * 0.1, height: altoOjo), Paint()..color = _tinta);
      if (parpado < 0.5) {
        canvas.drawCircle(centro + Offset(s * 0.018, -altoOjo * 0.22), s * 0.018, Paint()..color = Colors.white);
      }
    }

    // Mejillas.
    for (final cx in [s * 0.27, s * 0.73]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, s * 0.62), width: s * 0.1, height: s * 0.05),
        Paint()..color = const Color(0xFFFF8A80).withValues(alpha: 0.45),
      );
    }

    // Boca: sonrisa; se abre al hablar; "o" pequeña al pensar.
    final bocaCentro = Offset(s * 0.5, s * 0.66) + mirada * 0.4;
    if (estado == EstadoVidrin.pensando) {
      canvas.drawCircle(
        bocaCentro,
        s * 0.025,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.025
          ..color = _tinta,
      );
    } else if (estado == EstadoVidrin.hablando && boca > 0.15) {
      canvas.drawOval(
        Rect.fromCenter(center: bocaCentro + Offset(0, s * 0.01), width: s * 0.14, height: s * 0.04 + s * 0.07 * boca),
        Paint()..color = _tinta,
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(center: bocaCentro - Offset(0, s * 0.03), width: s * 0.18, height: s * 0.1),
        0.15 * math.pi,
        0.7 * math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = s * 0.03
          ..color = _tinta,
      );
    }

    _accesorio(canvas, s);

    // Destello ámbar en la esquina (su "chispa" de IA); gira al pensar.
    final chispa = Offset(s * 0.84, s * 0.14);
    final giro = estado == EstadoVidrin.pensando ? fase * math.pi * 4 : 0.0;
    final r = s * 0.09;
    final estrella = Path();
    for (var i = 0; i < 8; i++) {
      final ang = giro + i * math.pi / 4;
      final radio = i.isEven ? r : r * 0.38;
      final p = chispa + Offset(math.cos(ang) * radio, math.sin(ang) * radio);
      if (i == 0) {
        estrella.moveTo(p.dx, p.dy);
      } else {
        estrella.lineTo(p.dx, p.dy);
      }
    }
    estrella.close();
    canvas
      ..drawPath(estrella, Paint()..color = _ambar)
      ..drawPath(
        estrella,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.012
          ..color = Colors.white,
      );
  }

  /// Premios: casco, lentes, corona, gorra, moño, audífonos o medalla.
  void _accesorio(Canvas canvas, double s) {
    switch (accesorio) {
      case AccesorioVidrin.ninguno:
        return;
      case AccesorioVidrin.casco:
        final casco = Path()
          ..moveTo(s * 0.18, s * 0.2)
          ..quadraticBezierTo(s * 0.2, -s * 0.06, s * 0.5, -s * 0.06)
          ..quadraticBezierTo(s * 0.8, -s * 0.06, s * 0.82, s * 0.2)
          ..close();
        canvas
          ..drawPath(casco, Paint()..color = const Color(0xFFFACC15))
          ..drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.08, s * 0.17, s * 0.84, s * 0.07), Radius.circular(s * 0.035)),
            Paint()..color = const Color(0xFFEAB308),
          )
          ..drawRect(Rect.fromLTWH(s * 0.46, -s * 0.05, s * 0.08, s * 0.23), Paint()..color = const Color(0xFFEAB308));
      case AccesorioVidrin.lentes:
        final vidrio = Paint()..color = const Color(0xFF0B1220);
        for (final cx in [s * 0.37, s * 0.63]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset(cx, s * 0.48), width: s * 0.22, height: s * 0.15),
              Radius.circular(s * 0.05),
            ),
            vidrio,
          );
          canvas.drawLine(
            Offset(cx - s * 0.06, s * 0.44),
            Offset(cx - s * 0.02, s * 0.44),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.6)
              ..strokeWidth = s * 0.02
              ..strokeCap = StrokeCap.round,
          );
        }
        canvas.drawLine(Offset(s * 0.48, s * 0.46), Offset(s * 0.52, s * 0.46), vidrio..strokeWidth = s * 0.03);
      case AccesorioVidrin.corona:
        final corona = Path()
          ..moveTo(s * 0.28, s * 0.12)
          ..lineTo(s * 0.26, -s * 0.06)
          ..lineTo(s * 0.38, s * 0.04)
          ..lineTo(s * 0.5, -s * 0.09)
          ..lineTo(s * 0.62, s * 0.04)
          ..lineTo(s * 0.74, -s * 0.06)
          ..lineTo(s * 0.72, s * 0.12)
          ..close();
        canvas
          ..drawPath(corona, Paint()..color = const Color(0xFFFBBF24))
          ..drawPath(
            corona,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.015
              ..color = const Color(0xFFB45309),
          )
          ..drawCircle(Offset(s * 0.5, s * 0.06), s * 0.03, Paint()..color = const Color(0xFFF43F5E));
      case AccesorioVidrin.gorra:
        final copa = Path()
          ..moveTo(s * 0.2, s * 0.19)
          ..quadraticBezierTo(s * 0.22, -s * 0.05, s * 0.5, -s * 0.05)
          ..quadraticBezierTo(s * 0.78, -s * 0.05, s * 0.8, s * 0.19)
          ..close();
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.02, s * 0.14, s * 0.5, s * 0.08), Radius.circular(s * 0.04)),
            Paint()..color = const Color(0xFF1D4ED8),
          )
          ..drawPath(copa, Paint()..color = const Color(0xFF2563EB))
          ..drawLine(
            Offset(s * 0.5, -s * 0.04),
            Offset(s * 0.5, s * 0.18),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.35)
              ..strokeWidth = s * 0.015,
          )
          ..drawCircle(Offset(s * 0.5, -s * 0.05), s * 0.025, Paint()..color = const Color(0xFF1D4ED8));
      case AccesorioVidrin.mono:
        final rojo = Paint()..color = const Color(0xFFE11D48);
        final centro = Offset(s * 0.5, s * 0.82);
        canvas
          ..drawPath(
            Path()
              ..moveTo(centro.dx, centro.dy)
              ..lineTo(centro.dx - s * 0.15, centro.dy - s * 0.07)
              ..lineTo(centro.dx - s * 0.15, centro.dy + s * 0.07)
              ..close(),
            rojo,
          )
          ..drawPath(
            Path()
              ..moveTo(centro.dx, centro.dy)
              ..lineTo(centro.dx + s * 0.15, centro.dy - s * 0.07)
              ..lineTo(centro.dx + s * 0.15, centro.dy + s * 0.07)
              ..close(),
            rojo,
          )
          ..drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: centro, width: s * 0.07, height: s * 0.08),
                Radius.circular(s * 0.02)),
            Paint()..color = const Color(0xFF9F1239),
          );
      case AccesorioVidrin.audifonos:
        canvas.drawArc(
          Rect.fromLTWH(s * 0.1, -s * 0.04, s * 0.8, s * 0.9),
          math.pi * 1.05,
          math.pi * 0.9,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.05
            ..strokeCap = StrokeCap.round
            ..color = const Color(0xFF1F2937),
        );
        for (final x in [s * 0.02, s * 0.84]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x, s * 0.34, s * 0.14, s * 0.24), Radius.circular(s * 0.06)),
            Paint()..color = const Color(0xFF7C3AED),
          );
        }
      case AccesorioVidrin.medalla:
        Paint cinta(Color color) => Paint()
          ..color = color
          ..strokeWidth = s * 0.05
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(Offset(s * 0.4, s * 0.74), Offset(s * 0.5, s * 0.86), cinta(const Color(0xFF2563EB)))
          ..drawLine(Offset(s * 0.6, s * 0.74), Offset(s * 0.5, s * 0.86), cinta(const Color(0xFFDC2626)))
          ..drawCircle(Offset(s * 0.5, s * 0.9), s * 0.075, Paint()..color = const Color(0xFFFBBF24))
          ..drawCircle(
            Offset(s * 0.5, s * 0.9),
            s * 0.075,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = s * 0.015
              ..color = const Color(0xFFB45309),
          )
          ..drawCircle(Offset(s * 0.5, s * 0.9), s * 0.03, Paint()..color = const Color(0xFFFDE68A));
    }
  }

  @override
  bool shouldRepaint(_VidrinPainter old) =>
      old.parpado != parpado ||
      old.boca != boca ||
      old.fase != fase ||
      old.estado != estado ||
      old.accesorio != accesorio;
}

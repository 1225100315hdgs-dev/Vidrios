import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/acentos.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/animaciones.dart';

/// Qué está haciendo Vidrín (cambia su cara).
enum EstadoVidrin { reposo, pensando, hablando }

/// Vidrín: el personaje de la IA. Es una ventana con la luz prendida y cara:
/// flota suavemente, parpadea, mira hacia arriba y titila cuando piensa, y
/// mueve la boca cuando responde. Dibujado con código (sin imágenes).
class VidrinAvatar extends StatefulWidget {
  const VidrinAvatar({
    super.key,
    this.tamano = 56,
    this.estado = EstadoVidrin.reposo,
    this.flotar = true,
    this.accesorio,
    this.marco,
  });

  final double tamano;

  /// Color del marco; si no se da, la tinta del tema.
  final Color? marco;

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
    final marco = widget.marco ?? FachadaTheme.of(context).tinta;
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
                  marco: marco,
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
    required this.marco,
    this.accesorio = AccesorioVidrin.ninguno,
  });

  final AccesorioVidrin accesorio;
  final Color marco;

  final EstadoVidrin estado;
  final double parpado;
  final double boca;
  final double fase;

  static const _tinta = AppPalette.tinta;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final fuera = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.08, s * 0.07, s * 0.84, s * 0.86),
      Radius.circular(s * 0.24),
    );
    final grosor = s * 0.075;
    final dentro = fuera.deflate(grosor);

    // Marco y vidrio encendido. Al pensar, la luz titila.
    final titila = estado == EstadoVidrin.pensando ? (math.sin(fase * math.pi * 12) + 1) / 2 : 0.0;
    canvas
      ..drawRRect(fuera, Paint()..color = marco)
      ..drawRRect(dentro, Paint()..color = Color.lerp(AppPalette.luz, AppPalette.cal, titila * 0.55)!);

    // Cruceta tenue: recuerda que es una ventana sin tapar la cara.
    final cruceta = Paint()
      ..color = const Color(0xFFF0BE3A)
      ..strokeWidth = s * 0.03;
    canvas
      ..drawLine(Offset(s * 0.5, dentro.top), Offset(s * 0.5, dentro.bottom), cruceta)
      ..drawLine(Offset(dentro.left, s * 0.36), Offset(dentro.right, s * 0.36), cruceta);

    // Ojos: miran arriba cuando piensa.
    final mirada = estado == EstadoVidrin.pensando ? Offset(s * 0.03, -s * 0.05) : Offset.zero;
    final altoOjo = s * 0.13 * (1 - parpado * 0.9);
    for (final cx in [s * 0.37, s * 0.63]) {
      final centro = Offset(cx, s * 0.48) + mirada;
      canvas.drawOval(Rect.fromCenter(center: centro, width: s * 0.105, height: altoOjo), Paint()..color = _tinta);
      if (parpado < 0.5) {
        canvas.drawCircle(centro + Offset(s * 0.018, -altoOjo * 0.22), s * 0.018, Paint()..color = Colors.white);
      }
    }

    // Mejillas.
    for (final cx in [s * 0.27, s * 0.73]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, s * 0.62), width: s * 0.1, height: s * 0.05),
        Paint()..color = Pintura.bugambilia.muro(Brightness.light).withValues(alpha: 0.42),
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

    // Chispa de IA en la esquina; gira al pensar.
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
      ..drawPath(
        estrella,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = s * 0.05
          ..color = marco,
      )
      ..drawPath(estrella, Paint()..color = Pintura.bugambilia.muro(Brightness.light));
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
          ..drawPath(casco, Paint()..color = const Color(0xFFFF7A3D))
          ..drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(s * 0.08, s * 0.17, s * 0.84, s * 0.07), Radius.circular(s * 0.035)),
            Paint()..color = const Color(0xFFC2401F),
          )
          ..drawRect(Rect.fromLTWH(s * 0.46, -s * 0.05, s * 0.08, s * 0.23), Paint()..color = const Color(0xFFC2401F));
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
          ..drawCircle(Offset(s * 0.5, s * 0.06), s * 0.03, Paint()..color = const Color(0xFFCF1F63));
      case AccesorioVidrin.gorra:
        final copa = Path()
          ..moveTo(s * 0.2, s * 0.19)
          ..quadraticBezierTo(s * 0.22, -s * 0.05, s * 0.5, -s * 0.05)
          ..quadraticBezierTo(s * 0.78, -s * 0.05, s * 0.8, s * 0.19)
          ..close();
        canvas
          ..drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(-s * 0.02, s * 0.14, s * 0.5, s * 0.08), Radius.circular(s * 0.04)),
            Paint()..color = const Color(0xFF16246F),
          )
          ..drawPath(copa, Paint()..color = const Color(0xFF2A45C8))
          ..drawLine(
            Offset(s * 0.5, -s * 0.04),
            Offset(s * 0.5, s * 0.18),
            Paint()
              ..color = Colors.white.withValues(alpha: 0.35)
              ..strokeWidth = s * 0.015,
          )
          ..drawCircle(Offset(s * 0.5, -s * 0.05), s * 0.025, Paint()..color = const Color(0xFF16246F));
      case AccesorioVidrin.mono:
        final rojo = Paint()..color = const Color(0xFFCF1F63);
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
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: centro, width: s * 0.07, height: s * 0.08),
              Radius.circular(s * 0.02),
            ),
            Paint()..color = const Color(0xFF7A0F3A),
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
            ..color = const Color(0xFF1C1024),
        );
        for (final x in [s * 0.02, s * 0.84]) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x, s * 0.34, s * 0.14, s * 0.24), Radius.circular(s * 0.06)),
            Paint()..color = const Color(0xFF6D4BC9),
          );
        }
      case AccesorioVidrin.medalla:
        Paint cinta(Color color) => Paint()
          ..color = color
          ..strokeWidth = s * 0.05
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(Offset(s * 0.4, s * 0.74), Offset(s * 0.5, s * 0.86), cinta(const Color(0xFF2A45C8)))
          ..drawLine(Offset(s * 0.6, s * 0.74), Offset(s * 0.5, s * 0.86), cinta(const Color(0xFFC2401F)))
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
      old.marco != marco ||
      old.accesorio != accesorio;
}

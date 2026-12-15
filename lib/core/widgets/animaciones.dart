import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

/// Animaciones que se repiten sin fin (fondo, Vidrín). Las pruebas las
/// apagan en test/flutter_test_config.dart para que pumpAndSettle termine.
class AnimacionesContinuas {
  AnimacionesContinuas._();
  static bool activas = true;

  /// true si se deben correr en este contexto.
  static bool en(BuildContext context) =>
      activas && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
}

/// Reduce un poco el tamaño mientras se presiona (microanimación de botón).
class PressableScale extends StatefulWidget {
  const PressableScale({super.key, required this.child, this.onTap, this.escala = 0.97});

  final Widget child;
  final VoidCallback? onTap;
  final double escala;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  bool _presionado = false;

  void _cambiar(bool v) {
    if (widget.onTap == null || _presionado == v) return;
    // Vibración muy ligera al tocar: se siente como presionar un botón real.
    if (v) HapticFeedback.selectionClick();
    setState(() => _presionado = v);
  }

  @override
  Widget build(BuildContext context) {
    final animar = !MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: (_) => _cambiar(true),
      onPointerUp: (_) => _cambiar(false),
      onPointerCancel: (_) => _cambiar(false),
      child: AnimatedScale(
        scale: _presionado && animar ? widget.escala : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Reflejo de luz que sigue al dedo sobre una superficie de vidrio: al tocar
/// aparece un brillo suave bajo el dedo, se mueve con él y se desvanece al
/// soltar.
class ReflejoToque extends StatefulWidget {
  const ReflejoToque({super.key, required this.child, required this.radio, this.color});

  final Widget child;
  final double radio;
  final Color? color;

  @override
  State<ReflejoToque> createState() => _ReflejoToqueState();
}

class _ReflejoToqueState extends State<ReflejoToque> {
  Offset? _punto;
  bool _visible = false;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final color = widget.color ??
        (Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.7));
    return Listener(
      onPointerDown: (e) => setState(() {
        _punto = e.localPosition;
        _visible = true;
      }),
      onPointerMove: (e) => setState(() => _punto = e.localPosition),
      onPointerUp: (_) => setState(() => _visible = false),
      onPointerCancel: (_) => setState(() => _visible = false),
      child: Stack(children: [
        widget.child,
        if (_punto != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedOpacity(
                opacity: _visible ? 1 : 0,
                duration: Duration(milliseconds: _visible ? 90 : 420),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.radio),
                  child: CustomPaint(painter: _Brillo(_punto!, color)),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _Brillo extends CustomPainter {
  _Brillo(this.punto, this.color);
  final Offset punto;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.max(size.shortestSide * 0.9, 80.0);
    canvas.drawCircle(
      punto,
      r,
      Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: punto, radius: r)),
    );
  }

  @override
  bool shouldRepaint(_Brillo old) => old.punto != punto || old.color != color;
}

/// Número que "cuenta" desde 0 hasta [valor] al aparecer (y entre valores
/// cuando cambia). [formato] convierte el número a texto (por ejemplo, a
/// pesos).
class NumeroAnimado extends StatelessWidget {
  const NumeroAnimado({
    super.key,
    required this.valor,
    required this.formato,
    this.style,
    this.duracion = const Duration(milliseconds: 900),
  });

  final num valor;
  final String Function(num v) formato;
  final TextStyle? style;
  final Duration duracion;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(formato(valor), style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valor.toDouble()),
      duration: duracion,
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text(
        formato(valor is int ? v.round() : v),
        style: style,
      ),
    );
  }
}

/// Aparición escalonada para elementos de una lista: cada elemento entra
/// con un pequeño retraso según su [indice] (máximo 8 pasos).
class EntradaEscalonada extends StatefulWidget {
  const EntradaEscalonada({super.key, required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  State<EntradaEscalonada> createState() => _EntradaEscalonadaState();
}

class _EntradaEscalonadaState extends State<EntradaEscalonada>
    with SingleTickerProviderStateMixin {
  static const _paso = 45;
  static const _duracion = 380;

  // El retraso va dentro de la misma animación (Interval), sin Timers.
  late final int _retraso = _paso * math.min(math.max(widget.indice, 0), 8);
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: _retraso + _duracion))
    ..forward();
  late final Animation<double> _curva = CurvedAnimation(
    parent: _c,
    curve: Interval(_retraso / (_retraso + _duracion), 1, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _curva,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(_curva),
        child: widget.child,
      ),
    );
  }
}

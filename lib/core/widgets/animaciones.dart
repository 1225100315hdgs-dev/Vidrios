import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

/// Animaciones que se repiten sin fin (fondo, Vidrín). Las pruebas las
/// apagan en test/flutter_test_config.dart para que pumpAndSettle termine.
class AnimacionesContinuas {
  AnimacionesContinuas._();
  static bool activas = true;

  /// true si se deben correr en este contexto.
  static bool en(BuildContext context) => activas && !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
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
      return Text(formato(valor), maxLines: 1, style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valor.toDouble()),
      duration: duracion,
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text(formato(valor is int ? v.round() : v), maxLines: 1, style: style),
    );
  }
}

/// Aparición discreta de los elementos de una lista: solo se aclaran, sin
/// brincar de lugar. El movimiento se guarda para las piezas de vidrio.
class EntradaEscalonada extends StatefulWidget {
  const EntradaEscalonada({super.key, required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  State<EntradaEscalonada> createState() => _EntradaEscalonadaState();
}

class _EntradaEscalonadaState extends State<EntradaEscalonada> with SingleTickerProviderStateMixin {
  static const _paso = 25;
  static const _duracion = 220;

  // El retraso va dentro de la misma animación (Interval), sin Timers.
  late final int _retraso = _paso * math.min(math.max(widget.indice, 0), 6);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _retraso + _duracion),
  )..forward();
  late final Animation<double> _curva = CurvedAnimation(
    parent: _c,
    curve: Interval(_retraso / (_retraso + _duracion), 1, curve: Curves.easeOut),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? widget.child : FadeTransition(opacity: _curva, child: widget.child);
}

import 'package:material_ui/material_ui.dart';

/// Franja del color de la página detrás de la hora (y de la barra de título, si
/// la hay). En las pantallas que empiezan con la sala a todo lo alto aparece al
/// bajar [desde] píxeles, para que lo que se desliza no se encime.
class VeloEstado extends StatefulWidget {
  const VeloEstado({super.key, required this.child, required this.desde});

  final Widget child;
  final double desde;

  @override
  State<VeloEstado> createState() => _VeloEstadoState();
}

class _VeloEstadoState extends State<VeloEstado> {
  bool _visible = false;

  bool _alDeslizar(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      final visible = n.metrics.pixels > widget.desde;
      if (visible != _visible) setState(() => _visible = visible);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      NotificationListener<ScrollNotification>(onNotification: _alDeslizar, child: widget.child),
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: MediaQuery.paddingOf(context).top,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: const Duration(milliseconds: 160),
            child: ColoredBox(color: Theme.of(context).colorScheme.surface),
          ),
        ),
      ),
    ],
  );
}

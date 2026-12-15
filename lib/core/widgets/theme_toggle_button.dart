import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/theme_mode_provider.dart';

/// Botón sol/luna para el AppBar: cambia entre claro y oscuro con un giro.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      key: const Key('boton_tema'),
      tooltip: oscuro ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro',
      onPressed: () => ref
          .read(themeModeProvider.notifier)
          .alternar(Theme.of(context).brightness),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, a) => RotationTransition(
          turns: Tween(begin: 0.6, end: 1.0).animate(a),
          child: ScaleTransition(scale: a, child: child),
        ),
        child: Icon(
          oscuro ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(oscuro),
        ),
      ),
    );
  }
}

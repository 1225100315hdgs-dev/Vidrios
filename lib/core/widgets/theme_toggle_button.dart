import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/iconos.dart';
import '../theme/theme_mode_provider.dart';
import 'botones.dart';

/// Apaga o prende la sala: luna de día, sol de noche.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key, this.color});

  /// Fondo del círculo (por ejemplo, encima de la escena de Inicio).
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noche = Theme.of(context).brightness == Brightness.dark;
    return BotonIcono(
      key: const Key('boton_tema'),
      icono: noche ? Iconos.sol : Iconos.luna,
      tooltip: noche ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro',
      color: color,
      onPressed: () => ref.read(themeModeProvider.notifier).alternar(Theme.of(context).brightness),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/theme_mode_provider.dart';

/// El sol de la calle es el botón de claro y oscuro: al tocarlo se mete y
/// sale la luna, y al revés. En Inicio está en el cielo del cerro; en las
/// demás pestañas, en el encabezado.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key, this.tam = 34});

  /// Diámetro del dibujo. El área para tocar nunca baja de 48.
  final double tam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final noche = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      key: const Key('boton_tema'),
      tooltip: noche ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro',
      padding: const EdgeInsets.all(6),
      onPressed: () => ref.read(themeModeProvider.notifier).alternar(Theme.of(context).brightness),
      icon: ClipRect(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          // Uno baja al horizonte y el otro sube desde ahí.
          transitionBuilder: (child, a) => SlideTransition(
            position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a),
            child: child,
          ),
          child: CustomPaint(
            key: ValueKey(noche),
            size: Size.square(tam),
            painter: PintorAstro(noche: noche, tinta: Theme.of(context).colorScheme.onSurface),
          ),
        ),
      ),
    );
  }
}

/// Sol con rayos de tinta, o luna creciente.
class PintorAstro extends CustomPainter {
  const PintorAstro({required this.noche, required this.tinta});
  final bool noche;
  final Color tinta;

  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), r = s.shortestSide / 2;
    if (noche) {
      final luna = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: c, radius: r * 0.82)),
        Path()..addOval(Rect.fromCircle(center: c + Offset(r * 0.42, -r * 0.26), radius: r * 0.66)),
      );
      canvas.drawPath(luna, Paint()..color = AppPalette.luna);
      return;
    }
    final rayo = Paint()
      ..color = tinta
      ..strokeWidth = r * 0.13
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * r * 0.76, c + d * r * 0.92, rayo);
    }
    canvas.drawCircle(c, r * 0.56, Paint()..color = AppPalette.sol);
  }

  @override
  bool shouldRepaint(PintorAstro o) => o.noche != noche || o.tinta != tinta;
}

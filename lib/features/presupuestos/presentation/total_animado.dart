import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/dinero.dart';

/// Importe que "cuenta" hasta su nuevo valor cuando cambia.
class TotalAnimado extends StatelessWidget {
  const TotalAnimado({super.key, required this.centavos, this.estilo});
  final int centavos;

  /// Si no se da, el estilo de alrededor.
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: centavos.toDouble()),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text(Dinero.formatear(v.round()), semanticsLabel: Dinero.formatear(centavos), maxLines: 1, style: estilo),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/dinero.dart';

/// Indicador de pasos tipo Stepper horizontal: círculos numerados unidos por
/// una línea que se llena con degradado al avanzar.
class CabeceraPasos extends StatelessWidget {
  const CabeceraPasos({
    super.key,
    required this.paso,
    required this.pasos,
    this.alTocar,
  });

  final int paso;
  final List<String> pasos;
  final ValueChanged<int>? alTocar;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: 'Paso ${paso + 1} de ${pasos.length}: ${pasos[paso]}',
      child: Row(
        children: [
          for (var i = 0; i < pasos.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: i <= paso ? 1 : 0),
                      duration: const Duration(milliseconds: 350),
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 3,
                        color: c.primary,
                        backgroundColor: c.outlineVariant,
                      ),
                    ),
                  ),
                ),
              ),
            InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: alTocar == null ? null : () => alTocar!(i),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: i <= paso
                        ? LinearGradient(colors: [c.primary, c.tertiary])
                        : null,
                    color: i <= paso ? null : c.surfaceContainerHighest,
                    border: Border.all(
                        color: i == paso ? c.primaryContainer : c.outlineVariant,
                        width: i == paso ? 3 : 1),
                  ),
                  alignment: Alignment.center,
                  child: i < paso
                      ? Icon(Icons.check_rounded, size: 18, color: c.onPrimary)
                      : Text('${i + 1}',
                          style: t.labelLarge?.copyWith(
                              color: i <= paso ? c.onPrimary : c.onSurfaceVariant)),
                ),
                const SizedBox(height: 4),
                Text(pasos[i],
                    style: t.labelSmall?.copyWith(
                        color: i == paso ? c.primary : c.onSurfaceVariant,
                        fontWeight: i == paso ? FontWeight.w700 : FontWeight.w500)),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}

/// Importe que "cuenta" hasta su nuevo valor cuando cambia.
class TotalAnimado extends StatelessWidget {
  const TotalAnimado({super.key, required this.centavos, this.estilo});
  final int centavos;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: centavos.toDouble()),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(
        Dinero.formatear(v.round()),
        semanticsLabel: Dinero.formatear(centavos),
        style: estilo ??
            t.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary),
      ),
    );
  }
}

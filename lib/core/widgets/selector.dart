import 'package:material_ui/material_ui.dart';

import '../theme/fachada_theme.dart';

/// Elegir una de dos a cuatro opciones cortas: una franja suave y, encima, la
/// píldora de tinta que se recorre a la elegida.
class Selector<T> extends StatelessWidget {
  const Selector({super.key, required this.opciones, required this.valor, required this.alCambiar});

  /// Valor → texto, en el orden en que se muestran.
  final Map<T, String> opciones;
  final T valor;
  final ValueChanged<T> alCambiar;

  static const double alto = 54;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final valores = opciones.keys.toList();
    final n = valores.length;
    final i = valores.indexOf(valor);
    return SizedBox(
      height: alto,
      child: Material(
        color: k.bloque,
        borderRadius: BorderRadius.circular(alto / 2),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: Stack(
            children: [
              if (i >= 0)
                AnimatedAlign(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment(n == 1 ? 0 : -1 + 2 * i / (n - 1), 0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / n,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: k.tinta, borderRadius: BorderRadius.circular(alto / 2)),
                    ),
                  ),
                ),
              Row(
                children: [
                  for (final v in valores)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: v == valor,
                        inMutuallyExclusiveGroup: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(alto / 2),
                          onTap: () => alCambiar(v),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  opciones[v]!,
                                  maxLines: 1,
                                  style: t.labelLarge?.copyWith(color: v == valor ? k.sobreTinta : c.onSurface),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../theme/showroom.dart';

/// Elegir una de dos a cuatro opciones cortas: una franja suave y, encima, la
/// hoja que se recorre a la elegida.
class Selector<T> extends StatelessWidget {
  const Selector({super.key, required this.opciones, required this.valor, required this.alCambiar});

  /// Valor → texto, en el orden en que se muestran.
  final Map<T, String> opciones;
  final T valor;
  final ValueChanged<T> alCambiar;

  static const double alto = 48;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final valores = opciones.keys.toList();
    final n = valores.length;
    final i = valores.indexOf(valor);
    return SizedBox(
      height: alto,
      child: Material(
        color: k.noche ? (k.dentroDeHoja ? k.pagina : k.hoja) : k.suave,
        borderRadius: BorderRadius.circular(alto / 2),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(4),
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
                      decoration: BoxDecoration(
                        color: k.noche ? k.marcado : k.hoja,
                        borderRadius: BorderRadius.circular(alto / 2),
                        boxShadow: k.noche
                            ? null
                            : [
                                BoxShadow(
                                  color: k.tinta.withValues(alpha: 0.14),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                      ),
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
                                  style: t.labelLarge?.copyWith(
                                    color: v == valor ? k.tinta : k.tenue,
                                    fontWeight: v == valor ? FontWeight.w600 : FontWeight.w500,
                                  ),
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

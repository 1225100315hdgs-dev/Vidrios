import 'package:material_ui/material_ui.dart';

import '../theme/barras_sistema.dart';
import '../theme/fachada_theme.dart';
import 'barra_inferior.dart';

/// Franja de tinta pegada abajo con el total en letra de barda y el botón
/// para seguir. Es el guardapolvo de las pantallas donde se arma algo.
class BarraTotal extends StatelessWidget {
  const BarraTotal({
    super.key,
    required this.etiqueta,
    this.valor = '',
    this.cifra,
    required this.boton,
    this.claveValor,
  });

  final String etiqueta;
  final String valor;

  /// En lugar de [valor], por ejemplo un importe que se anima. Toma el estilo
  /// de la barra.
  final Widget? cifra;

  /// Normalmente un `PrimaryButton(enBarra: true, expandido: false)`.
  final Widget boton;
  final Key? claveValor;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    return BarrasSistema(
      fondo: k.barra,
      child: Container(
        decoration: BoxDecoration(
          color: k.barra,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(BarraInferior.radio)),
        ),
        padding: EdgeInsets.fromLTRB(22, 14, 14, 14 + MediaQuery.viewPaddingOf(context).bottom),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(etiqueta, maxLines: 1, style: t.labelMedium?.copyWith(color: k.sobreBarra)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: DefaultTextStyle(
                      style: (t.headlineMedium ?? const TextStyle()).copyWith(color: k.sobreBarra),
                      maxLines: 1,
                      child: cifra ?? Text(valor, key: claveValor),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            boton,
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/barras_sistema.dart';
import '../theme/showroom.dart';

/// Hoja pegada abajo con el total y el botón para seguir, en las pantallas
/// donde se arma algo.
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

  /// Normalmente un `PrimaryButton(expandido: false)`.
  final Widget boton;
  final Key? claveValor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final k = Showroom.of(context);
    final t = tema.textTheme;
    return BarrasSistema(
      fondo: k.hoja,
      child: Container(
        decoration: BoxDecoration(
          color: k.hoja,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: k.noche ? Border(top: BorderSide(color: k.linea)) : null,
          boxShadow: k.noche
              ? null
              : [BoxShadow(color: k.tinta.withValues(alpha: 0.10), blurRadius: 30, offset: const Offset(0, -8))],
        ),
        padding: EdgeInsets.fromLTRB(22, 13, 14, 13 + MediaQuery.viewPaddingOf(context).bottom),
        child: Theme(
          data: AppTheme.enHoja(tema),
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
                      child: Text(etiqueta, maxLines: 1, style: t.bodySmall?.copyWith(color: k.tenue)),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: DefaultTextStyle(
                        style: (t.headlineMedium ?? const TextStyle()).copyWith(color: k.tinta),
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
      ),
    );
  }
}

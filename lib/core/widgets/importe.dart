import 'package:material_ui/material_ui.dart';

import '../utilidades/dinero.dart';

/// Un importe con los centavos más chicos. Con [animado] cuenta desde cero al
/// aparecer.
class Importe extends StatelessWidget {
  const Importe(this.centavos, {super.key, this.estilo, this.animado = false});

  final int centavos;

  /// Si no se da, el del texto alrededor.
  final TextStyle? estilo;
  final bool animado;

  /// Separa «$2,267.57» en «$2,267» y «.57».
  static (String, String) partes(String importe) {
    final punto = importe.lastIndexOf('.');
    return punto < 0 ? (importe, '') : (importe.substring(0, punto), importe.substring(punto));
  }

  @override
  Widget build(BuildContext context) {
    final base = estilo ?? DefaultTextStyle.of(context).style;
    final tam = base.fontSize ?? 24;
    Widget pinta(int valor) {
      final (enteros, decimales) = partes(Dinero.formatear(valor));
      return Text.rich(
        TextSpan(
          text: enteros,
          children: [
            TextSpan(
              text: decimales,
              style: TextStyle(fontSize: tam * 0.6, letterSpacing: -tam * 0.014),
            ),
          ],
        ),
        maxLines: 1,
        style: base,
      );
    }

    return Semantics(
      label: Dinero.formatear(centavos),
      excludeSemantics: true,
      child: !animado || MediaQuery.disableAnimationsOf(context)
          ? pinta(centavos)
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: centavos.toDouble()),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => pinta(v.round()),
            ),
    );
  }
}

/// Un importe al final de un renglón. Si no cabe (letra grande o un total muy
/// largo) se encoge en lugar de salirse.
class ImporteFila extends StatelessWidget {
  const ImporteFila(this.texto, {super.key, this.estilo});

  final String texto;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.36),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(texto, maxLines: 1, style: estilo),
    ),
  );
}

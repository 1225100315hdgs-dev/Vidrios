import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';
import '../theme/showroom.dart';
import 'avance.dart';
import 'pieza.dart';

/// Medalla de vidrio: un hexágono grueso con un ícono grabado. Su color dice
/// qué tan difícil es; mientras no se gana, se ve apagada y lleva su avance
/// debajo.
class Medalla extends StatelessWidget {
  const Medalla({
    super.key,
    required this.icono,
    this.tinte = Tinte.cristal,
    this.tam = 76,
    this.ganada = true,
    this.avance,
  });

  final IconData icono;
  final Tinte tinte;
  final double tam;
  final bool ganada;

  /// Cuánto falta (0 a 1). Solo se muestra si no se ha ganado.
  final double? avance;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final luz = tinte == Tinte.humo ? k.tenue : tinte.aplicar(AppPalette.vidrioNoche);
    final dibujo = SizedBox.square(
      dimension: tam,
      child: Opacity(
        opacity: ganada ? 1 : 0.5,
        child: PiezaCentrada(
          'medalla',
          parte: 0.86,
          luz: luz,
          filtro: tinte.filtro ?? ImagenPieza.sinFiltro,
          grabado: Icon(icono, size: tam * 0.32, color: k.tinta),
        ),
      ),
    );
    if (avance == null) return dibujo;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        dibujo,
        // Ya ganada no lleva barra, pero sí su lugar: así todas quedan parejas.
        SizedBox(
          width: tam * 0.5,
          height: 4,
          child: ganada ? null : Avance(valor: avance!, alto: 4, color: k.vidrio),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../core/widgets/espacios.dart';

/// Pulso suave de los esqueletos de carga (como una luz que tarda en
/// prender). Sin degradados.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..repeat(reverse: true);
  late final Animation<double> _pulso = Tween(
    begin: 0.45,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? widget.child : FadeTransition(opacity: _pulso, child: widget.child);
}

/// Bloque redondeado para armar esqueletos ([circulo] = casita de una
/// persona).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.ancho, required this.alto, this.radio = 10, this.circulo = false});
  final double? ancho;
  final double alto;
  final double radio;
  final bool circulo;

  @override
  Widget build(BuildContext context) => Container(
    width: circulo ? alto : ancho,
    height: alto,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(circulo ? alto * 0.28 : radio),
    ),
  );
}

/// Cuadrícula esqueleto (catálogo, galería).
class GridEsqueleto extends StatelessWidget {
  const GridEsqueleto({super.key, this.columnas = 2, this.elementos = 6});
  final int columnas;
  final int elementos;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Cargando',
    child: Shimmer(
      child: GridView.count(
        crossAxisCount: columnas,
        physics: const NeverScrollableScrollPhysics(),
        padding: Espacios.lista(context, const EdgeInsets.all(16)),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.78,
        children: [
          for (var i = 0; i < elementos; i++)
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: SkeletonBox(alto: double.infinity, radio: 18)),
                SizedBox(height: 10),
                SkeletonBox(ancho: 110, alto: 14),
                SizedBox(height: 6),
                SkeletonBox(ancho: 70, alto: 12),
              ],
            ),
        ],
      ),
    ),
  );
}

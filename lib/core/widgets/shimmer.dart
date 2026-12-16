import 'package:material_ui/material_ui.dart';

import '../../core/widgets/espacios.dart';

/// Brillo que recorre los esqueletos de carga. Los colores salen del tema.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final base = c.surfaceContainerHighest;
    final luz = c.surfaceContainerLowest;
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (r) {
          final x = -1.0 + 3 * _c.value;
          return LinearGradient(
            begin: Alignment(x - 1, -0.3),
            end: Alignment(x, 0.3),
            colors: [base, luz, base],
            stops: const [0.25, 0.5, 0.75],
          ).createShader(r);
        },
        child: child,
      ),
    );
  }
}

/// Bloque gris redondeado para armar esqueletos.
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
          shape: circulo ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circulo ? null : BorderRadius.circular(radio),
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

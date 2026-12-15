import 'dart:ui' show FontFeature;

import 'package:material_ui/material_ui.dart';

import '../theme/cristal_theme.dart';
import 'animaciones.dart';
import 'glass_card.dart';

/// Tarjeta de indicador del dashboard: ícono en una pastilla de color,
/// valor grande y título.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.titulo,
    required this.valor,
    required this.icono,
    this.tono,
    this.detalle,
    this.onTap,
    this.numero,
    this.formato,
  });

  /// Si se da, el valor "cuenta" desde 0 al aparecer usando [formato]
  /// (y [valor] solo se usa para accesibilidad).
  final num? numero;
  final String Function(num v)? formato;

  final String titulo;
  final String valor;
  final IconData icono;

  /// Colores de la pastilla; por omisión, el de información.
  final Tono? tono;
  final String? detalle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = tono ?? CristalTheme.of(context).info;
    final texto = Theme.of(context).textTheme;
    final estiloValor = texto.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        fontFeatures: const [FontFeature.tabularFigures()]);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Stack(clipBehavior: Clip.none, children: [
        // Círculo de color tenue en la esquina: da profundidad al vidrio.
        Positioned(
          right: -34,
          top: -34,
          child: Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(shape: BoxShape.circle, color: t.fondo),
          ),
        ),
        Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: t.fondo,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: t.contenido, size: 22),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: valor,
              excludeSemantics: numero != null,
              child: numero == null
                  ? Text(valor, style: estiloValor)
                  : NumeroAnimado(
                      valor: numero!,
                      formato: formato ?? (v) => '${v.round()}',
                      style: estiloValor,
                    ),
            ),
          ),
          const SizedBox(height: 2),
          Text(titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: texto.bodySmall?.copyWith(color: c.onSurfaceVariant)),
          if (detalle != null)
            Text(detalle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: texto.labelSmall?.copyWith(color: t.contenido)),
        ],
      ),
      ]),
    );
  }
}

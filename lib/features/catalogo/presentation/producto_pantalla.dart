import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/prisma.dart';
import '../data/catalogo_repositorio.dart';
import '../data/favoritos.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';
import 'catalogo_pantalla.dart';
import 'muestra_vidrio.dart';

final _materialProvider =
    StreamProvider.autoDispose.family<MaterialCatalogo?, String>((ref, id) => ref
        .watch(catalogoRepositorioProvider)
        .materiales()
        .map((l) => l.where((m) => m.id == id).firstOrNull));

/// Detalle de un producto: muestra grande (Hero desde la cuadrícula),
/// características, precio y "Agregar a cotización".
class ProductoPantalla extends ConsumerWidget {
  const ProductoPantalla({super.key, required this.materialId});
  final String materialId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final async = ref.watch(_materialProvider(materialId));
    final m = async.value;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        actions: [
          if (m != null)
            BotonFavorito(id: m.id, favorito: ref.watch(favoritosProvider).contains(m.id)),
          if (m != null && esAdmin)
            IconButton(
              tooltip: 'Editar producto',
              onPressed: () => context.push(Rutas.materialEditar(m.id)),
              icon: const Icon(Icons.edit_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: FondoCristal(
        child: async.isLoading && m == null
            ? const Center(child: CircularProgressIndicator())
            : m == null
                ? const EstadoVacio(
                    icono: Icons.inventory_2_rounded,
                    titulo: 'Este producto ya no está en el catálogo')
                : _contenido(context, m),
      ),
      bottomNavigationBar: m == null || !m.activo
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: PrimaryButton(
                key: const Key('producto_agregar_cotizacion'),
                texto: 'Agregar a cotización',
                icono: Icons.add_shopping_cart_rounded,
                onPressed: () => context.push(Rutas.presupuestoNuevoCon(m.id)),
              ),
            ),
    );
  }

  Widget _contenido(BuildContext context, MaterialCatalogo m) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final ancho = MediaQuery.sizeOf(context).width;
    Widget dato(IconData i, String etiqueta, String valor) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: IconoTintado(i, tamano: 36),
          title: Text(etiqueta, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
          subtitle: Text(valor, style: t.titleSmall),
        );
    final hoja = (m.hojaAltoCm != null && m.hojaAnchoCm != null)
        ? '${Numero.medida(m.hojaAltoCm!)} × ${Numero.medida(m.hojaAnchoCm!)} cm'
        : null;
    return ListView(
      padding: Espacios.lista(context, EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 64, 16, 24)),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: AspectRatio(
              aspectRatio: ancho > 600 ? 1.6 : 1.15,
              child: MuestraVidrio(material: m, radio: 28),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(spacing: 8, children: [
          Chip(label: Text(TipoVisual.de(m).etiqueta)),
          Chip(label: Text(m.categoria)),
          if (!m.activo) const Chip(label: Text('Inactivo')),
        ]),
        const SizedBox(height: 8),
        Text(m.etiqueta, style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4)),
        const SizedBox(height: 8),
        const LineaPrisma(ancho: 36),
        const SizedBox(height: 10),
        Text.rich(TextSpan(children: [
          TextSpan(
              text: Dinero.formatear(m.precioCentavos),
              style: t.headlineSmall?.copyWith(color: c.primary, fontWeight: FontWeight.w800)),
          TextSpan(text: '  por ${m.unidad.etiqueta}', style: t.bodyMedium),
        ])),
        if (m.descripcion.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(m.descripcion, style: t.bodyLarge),
        ],
        const SizedBox(height: 16),
        GlassCard(
          desenfocar: true,
          child: Column(children: [
            dato(Icons.category_rounded, 'Tipo', m.tipoVidrio.isEmpty ? m.categoria : m.tipoVidrio),
            if (m.grosorMm > 0)
              dato(Icons.straighten_rounded, 'Grosor', '${Numero.corto(m.grosorMm)} mm'),
            dato(Icons.square_foot_rounded, 'Se vende por', m.unidad.etiqueta),
            if (hoja != null) dato(Icons.crop_rounded, 'Medida de la hoja', hoja),
            if (m.largoTramoCm != null)
              dato(Icons.linear_scale_rounded, 'Largo del tramo',
                  '${Numero.medida(m.largoTramoCm!)} cm'),
          ]),
        ),
      ],
    );
  }
}

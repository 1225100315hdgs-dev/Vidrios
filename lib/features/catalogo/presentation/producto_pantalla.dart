import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/catalogo_repositorio.dart';
import '../data/favoritos.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';
import 'catalogo_pantalla.dart';
import 'muestra_vidrio.dart';

final _materialProvider = StreamProvider.autoDispose.family<MaterialCatalogo?, String>(
  (ref, id) => ref.watch(catalogoRepositorioProvider).materiales().map((l) => l.where((m) => m.id == id).firstOrNull),
);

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
      appBar: m == null
          ? AppBar()
          : BarraMuro(
              pintura: MuestraVidrio.pintura(m),
              acciones: [
                BotonFavorito(id: m.id, favorito: ref.watch(favoritosProvider).contains(m.id)),
                if (esAdmin)
                  IconButton(
                    tooltip: 'Editar producto',
                    onPressed: () => context.push(Rutas.materialEditar(m.id)),
                    icon: const Icon(Icons.edit_rounded),
                  ),
              ],
            ),
      body: FondoApp(
        child: async.isLoading && m == null
            ? const Center(child: CircularProgressIndicator())
            : m == null
            ? const EstadoVacio(icono: Icons.inventory_2_rounded, titulo: 'Este producto ya no está en el catálogo')
            : _contenido(context, m),
      ),
      bottomNavigationBar: m == null || !m.activo
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: PrimaryButton(
                key: const Key('producto_agregar_cotizacion'),
                texto: 'Agregar a cotización',
                icono: Icons.add_rounded,
                onPressed: () => context.push(Rutas.presupuestoNuevoCon(m.id)),
              ),
            ),
    );
  }

  Widget _contenido(BuildContext context, MaterialCatalogo m) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final hoja = (m.hojaAltoCm != null && m.hojaAnchoCm != null)
        ? '${Numero.medida(m.hojaAltoCm!)} × ${Numero.medida(m.hojaAnchoCm!)} cm'
        : null;
    return ListView(
      padding: Espacios.lista(context, const EdgeInsets.only(bottom: 24)),
      children: [
        // La ventana de lado a lado, continuación de la barra de arriba.
        SizedBox(height: 320, child: MuestraVidrio(material: m, radio: 0)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.etiqueta, style: t.displaySmall),
              const SizedBox(height: 6),
              Text(
                [TipoVisual.de(m).etiqueta, m.categoria, if (!m.activo) 'Inactivo'].toSet().join(', '),
                style: t.titleSmall?.copyWith(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Dinero.formatear(m.precioCentavos),
                        style: t.displaySmall?.copyWith(color: c.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('por ${m.unidad.etiqueta}', style: t.titleSmall),
                ],
              ),
              if (m.descripcion.isNotEmpty) ...[const SizedBox(height: 14), Text(m.descripcion, style: t.bodyLarge)],
              const SizedBox(height: 24),
              FilaImporte('Tipo', m.tipoVidrio.isEmpty ? m.categoria : m.tipoVidrio),
              if (m.grosorMm > 0) FilaImporte('Grosor', '${Numero.corto(m.grosorMm)} mm'),
              FilaImporte('Se vende por', m.unidad.etiqueta),
              if (hoja != null) FilaImporte('Medida de la hoja', hoja),
              if (m.largoTramoCm != null) FilaImporte('Largo del tramo', '${Numero.medida(m.largoTramoCm!)} cm'),
            ],
          ),
        ),
      ],
    );
  }
}

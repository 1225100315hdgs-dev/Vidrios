import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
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
      extendBodyBehindAppBar: m != null,
      appBar: m == null
          ? AppBar()
          : AppBar(
              backgroundColor: Showroom.of(context).pagina.withValues(alpha: 0),
              actions: [
                BotonFavorito(id: m.id, favorito: ref.watch(favoritosProvider).contains(m.id)),
                if (esAdmin)
                  IconButton(
                    tooltip: 'Editar producto',
                    onPressed: () => context.push(Rutas.materialEditar(m.id)),
                    icon: const Icon(Iconos.editar),
                  ),
                const SizedBox(width: 8),
              ],
            ),
      body: FondoApp(
        child: async.isLoading && m == null
            ? const Center(child: CircularProgressIndicator())
            : m == null
            ? const EstadoVacio(icono: Iconos.paquete, titulo: 'Este producto ya no está en el catálogo')
            : _contenido(context, m),
      ),
      bottomNavigationBar: m == null || !m.activo
          ? null
          : SafeArea(
              minimum: const EdgeInsets.fromLTRB(AppTheme.margen, 8, AppTheme.margen, 14),
              child: PrimaryButton(
                key: const Key('producto_agregar_cotizacion'),
                texto: 'Agregar a cotización',
                icono: Iconos.mas,
                onPressed: () => context.push(Rutas.presupuestoNuevoCon(m.id)),
              ),
            ),
    );
  }

  Widget _contenido(BuildContext context, MaterialCatalogo m) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final hoja = (m.hojaAltoCm != null && m.hojaAnchoCm != null)
        ? '${Numero.medida(m.hojaAltoCm!)} × ${Numero.medida(m.hojaAnchoCm!)} cm'
        : null;
    final arriba = MediaQuery.paddingOf(context).top;
    return ListView(
      padding: Espacios.lista(context, const EdgeInsets.only(bottom: 24)),
      children: [
        // La muestra en grande, parada en la sala.
        Container(
          height: arriba + 330,
          padding: EdgeInsets.fromLTRB(28, arriba + 44, 20, 0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [k.pagina, k.fondoAlto, k.pagina],
              stops: const [0, 0.55, 1],
            ),
          ),
          child: MuestraVidrio(material: m),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(m.etiqueta, style: t.headlineLarge),
              const SizedBox(height: 4),
              Text(
                [TipoVisual.de(m).etiqueta, m.categoria, if (!m.activo) 'Inactivo'].toSet().join(', '),
                style: t.bodyMedium?.copyWith(color: k.tenue),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(Dinero.formatear(m.precioCentavos), style: t.displaySmall),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('por ${m.unidad.etiqueta}', style: t.bodyMedium?.copyWith(color: k.tenue)),
                ],
              ),
              if (m.descripcion.isNotEmpty) ...[const SizedBox(height: 14), Text(m.descripcion, style: t.bodyLarge)],
            ],
          ),
        ),
        const SizedBox(height: 22),
        Hoja(
          margen: const EdgeInsets.symmetric(horizontal: AppTheme.margen),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          child: Column(
            children: [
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

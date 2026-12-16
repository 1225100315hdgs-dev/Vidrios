import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/shimmer.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../data/catalogo_repositorio.dart';
import '../data/favoritos.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';
import 'muestra_vidrio.dart';

final _todosMaterialesProvider = StreamProvider.autoDispose<List<MaterialCatalogo>>(
    (ref) => ref.watch(catalogoRepositorioProvider).materiales());
final _todosAccesoriosProvider = StreamProvider.autoDispose<List<Accesorio>>(
    (ref) => ref.watch(catalogoRepositorioProvider).accesorios());

/// Filtro especial de favoritos (además de los tipos de vidrio).
const _favoritos = 'favoritos';

/// Filtro del catálogo (función pura, probada en catalogo_filtro_test).
List<MaterialCatalogo> filtrarCatalogo(
  List<MaterialCatalogo> todos, {
  required String consulta,
  String? filtro,
  Set<String> favoritos = const {},
  bool incluirInactivos = false,
}) {
  final q = Validadores.normalizar(consulta);
  return todos.where((m) {
    if (!incluirInactivos && !m.activo) return false;
    if (filtro == _favoritos && !favoritos.contains(m.id)) return false;
    if (filtro != null && filtro != _favoritos && TipoVisual.de(m).name != filtro) {
      return false;
    }
    return q.isEmpty ||
        Validadores.normalizar('${m.nombre} ${m.categoria} ${m.tipoVidrio}').contains(q);
  }).toList();
}

/// Catálogo: cuadrícula de vidrios con muestra, tipo, grosor y precio por
/// m², buscador, chips de filtro y favoritos; accesorios en lista.
class CatalogoPantalla extends ConsumerStatefulWidget {
  const CatalogoPantalla({super.key});

  @override
  ConsumerState<CatalogoPantalla> createState() => _CatalogoPantallaState();
}

class _CatalogoPantallaState extends ConsumerState<CatalogoPantalla> {
  int _seccion = 0; // 0 = vidrios y materiales, 1 = accesorios
  String _consulta = '';
  String? _filtro;

  Future<void> _cargarEjemplo() async {
    try {
      await ref.read(catalogoRepositorioProvider).cargarEjemplo();
      if (mounted) Avisos.snack(context, 'Catálogo de ejemplo cargado');
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 68,
        title: TituloPestana('Catálogo',
            subtitulo: switch (ref.watch(_todosMaterialesProvider).value?.length) {
              null || 0 => 'Tus vidrios, espejos y accesorios',
              1 => '1 producto',
              final n => '$n productos',
            }),
        actions: const [ThemeToggleButton(), SizedBox(width: 4)],
      ),
      floatingActionButton: esAdmin
          ? Padding(
              padding: EdgeInsets.only(bottom: Espacios.sobreBarra(context)),
              child: BotonFlotante(
                heroTag: 'fab_catalogo',
                onPressed: () => context.push(_seccion == 0
                    ? Rutas.materialEditar('nuevo')
                    : Rutas.accesorioEditar('nuevo')),
                icono: Icons.add_rounded,
                texto: _seccion == 0 ? 'Producto' : 'Accesorio',
              ),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: const Key('catalogo_buscar'),
              onChanged: (v) => setState(() => _consulta = v),
              decoration: const InputDecoration(
                hintText: 'Buscar vidrio, espejo o accesorio',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.window_rounded),
                    label: Text('Vidrios')),
                ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.hardware_rounded),
                    label: Text('Accesorios')),
              ],
              selected: {_seccion},
              onSelectionChanged: (s) => setState(() => _seccion = s.first),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _seccion == 0
                  ? KeyedSubtree(key: const ValueKey(0), child: _vidrios(esAdmin))
                  : KeyedSubtree(key: const ValueKey(1), child: _accesorios(esAdmin)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _vacioCatalogo(bool esAdmin) => EstadoVacio(
        icono: Icons.window_rounded,
        titulo: 'Tu catálogo está listo para llenarse',
        mensaje: esAdmin
            ? 'Agrega tus vidrios o empieza con el catálogo de ejemplo.'
            : 'El administrador todavía no carga productos.',
        accion: esAdmin
            ? FilledButton.icon(
                onPressed: _cargarEjemplo,
                icon: const Icon(Icons.playlist_add_rounded),
                label: const Text('Cargar catálogo de ejemplo'),
              )
            : null,
      );

  Widget _chips(List<MaterialCatalogo> todos) {
    final tipos = {for (final m in todos) TipoVisual.de(m)}.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    Widget chip(String? valor, String texto, {IconData? icono}) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: FilterChip(
            avatar: icono == null ? null : Icon(icono, size: 18),
            label: Text(texto),
            selected: _filtro == valor,
            onSelected: (_) => setState(() => _filtro = valor),
            showCheckmark: false,
          ),
        );
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
        children: [
          chip(null, 'Todos'),
          chip(_favoritos, 'Favoritos', icono: Icons.favorite_rounded),
          for (final t in tipos) chip(t.name, t.etiqueta),
        ],
      ),
    );
  }

  Widget _vidrios(bool esAdmin) {
    final favoritos = ref.watch(favoritosProvider);
    return ref.watch(_todosMaterialesProvider).when(
          loading: () => const GridEsqueleto(),
          error: (e, _) =>
              EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
          data: (todos) {
            if (todos.isEmpty) return _vacioCatalogo(esAdmin);
            final lista = filtrarCatalogo(todos,
                consulta: _consulta,
                filtro: _filtro,
                favoritos: favoritos,
                incluirInactivos: esAdmin);
            return Column(children: [
              _chips(todos.where((m) => esAdmin || m.activo).toList()),
              Expanded(
                child: lista.isEmpty
                    ? EstadoVacio(
                        icono: _filtro == _favoritos
                            ? Icons.favorite_border_rounded
                            : Icons.search_off_rounded,
                        titulo: _filtro == _favoritos
                            ? 'Aún no tienes favoritos'
                            : 'Nada coincide con tu búsqueda',
                        mensaje: _filtro == _favoritos
                            ? 'Toca el corazón de un producto para tenerlo a la mano.'
                            : 'Prueba con otra palabra o quita el filtro.',
                      )
                    : LayoutBuilder(builder: (context, caja) {
                        final columnas = (caja.maxWidth / 190).floor().clamp(2, 6);
                        return GridView.builder(
                          padding: EdgeInsets.fromLTRB(16, 8, 16, Espacios.finalDeLista(context, extra: 96)),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columnas,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.92,
                          ),
                          itemCount: lista.length,
                          itemBuilder: (context, i) => EntradaEscalonada(
                            indice: i,
                            child: TarjetaProducto(material: lista[i]),
                          ),
                        );
                      }),
              ),
            ]);
          },
        );
  }

  Widget _accesorios(bool esAdmin) {
    return ref.watch(_todosAccesoriosProvider).when(
          loading: () => const ListaEsqueleto(),
          error: (e, _) =>
              EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
          data: (todos) {
            if (todos.isEmpty) return _vacioCatalogo(esAdmin);
            final q = Validadores.normalizar(_consulta);
            final lista = todos
                .where((a) =>
                    (esAdmin || a.activo) &&
                    Validadores.normalizar('${a.nombre} ${a.categoria}').contains(q))
                .toList();
            if (lista.isEmpty) {
              return const EstadoVacio(
                  icono: Icons.search_off_rounded,
                  titulo: 'Nada coincide con tu búsqueda');
            }
            final c = Theme.of(context).colorScheme;
            return ListView.separated(
              padding: EdgeInsets.fromLTRB(16, 12, 16, Espacios.finalDeLista(context, extra: 96)),
              itemCount: lista.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final a = lista[i];
                return EntradaEscalonada(
                  indice: i,
                  child: Opacity(
                    opacity: a.activo ? 1 : 0.55,
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      onTap: esAdmin ? () => context.push(Rutas.accesorioEditar(a.id)) : null,
                      child: Row(children: [
                        CircleAvatar(
                          backgroundColor: c.tertiaryContainer,
                          foregroundColor: c.onTertiaryContainer,
                          child: const Icon(Icons.hardware_rounded),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.nombre, style: Theme.of(context).textTheme.titleSmall),
                              Text('${a.categoria}${a.activo ? '' : ' · Inactivo'}',
                                  style: TextStyle(color: c.onSurfaceVariant)),
                            ],
                          ),
                        ),
                        Text('${Dinero.formatear(a.precioCentavos)}\n/${a.unidad.etiqueta}',
                            textAlign: TextAlign.right,
                            style: Theme.of(context).textTheme.labelLarge),
                      ]),
                    ),
                  ),
                );
              },
            );
          },
        );
  }
}

/// Tarjeta de producto en la cuadrícula del catálogo.
class TarjetaProducto extends ConsumerWidget {
  const TarjetaProducto({super.key, required this.material});
  final MaterialCatalogo material;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = material;
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final favorito = ref.watch(favoritosProvider).contains(m.id);
    return Opacity(
      opacity: m.activo ? 1 : 0.55,
      child: GlassCard(
        padding: const EdgeInsets.all(10),
        onTap: () => context.push(Rutas.producto(m.id)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(children: [
                Positioned.fill(child: MuestraVidrio(material: m)),
                Positioned(
                  top: 4,
                  right: 4,
                  child: BotonFavorito(id: m.id, favorito: favorito, compacto: true),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Text(m.nombre,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
            Text(
              [
                TipoVisual.de(m).etiqueta,
                if (m.grosorMm > 0) '${Numero.corto(m.grosorMm)} mm',
                if (!m.activo) 'Inactivo',
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            Text.rich(TextSpan(children: [
              TextSpan(
                  text: Dinero.formatear(m.precioCentavos),
                  style: t.titleMedium?.copyWith(color: c.primary, fontWeight: FontWeight.w800)),
              TextSpan(text: ' /${m.unidad.etiqueta}', style: t.bodySmall),
            ])),
          ],
        ),
      ),
    );
  }
}

/// Corazón de favorito con animación de rebote.
class BotonFavorito extends ConsumerWidget {
  const BotonFavorito(
      {super.key, required this.id, required this.favorito, this.compacto = false});
  final String id;
  final bool favorito;
  final bool compacto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = Theme.of(context).colorScheme;
    return Material(
      color: c.surface.withValues(alpha: compacto ? 0.75 : 0),
      shape: const CircleBorder(),
      child: IconButton(
        key: Key('favorito_$id'),
        tooltip: favorito ? 'Quitar de favoritos' : 'Agregar a favoritos',
        visualDensity: compacto ? VisualDensity.compact : null,
        onPressed: () => ref.read(favoritosProvider.notifier).alternar(id),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, a) => ScaleTransition(
              scale: Tween(begin: 0.4, end: 1.0)
                  .animate(CurvedAnimation(parent: a, curve: Curves.elasticOut)),
              child: child),
          child: Icon(
            favorito ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            key: ValueKey(favorito),
            color: favorito ? c.error : c.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

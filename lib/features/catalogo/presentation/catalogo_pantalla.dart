import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/selector.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/shimmer.dart';
import '../data/catalogo_repositorio.dart';
import '../data/favoritos.dart';
import '../domain/catalogo.dart';
import '../domain/tipo_vidrio.dart';
import 'muestra_vidrio.dart';

final _todosMaterialesProvider = StreamProvider.autoDispose<List<MaterialCatalogo>>(
  (ref) => ref.watch(catalogoRepositorioProvider).materiales(),
);
final _todosAccesoriosProvider = StreamProvider.autoDispose<List<Accesorio>>(
  (ref) => ref.watch(catalogoRepositorioProvider).accesorios(),
);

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
    return q.isEmpty || Validadores.normalizar('${m.nombre} ${m.categoria} ${m.tipoVidrio}').contains(q);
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
        toolbarHeight: 66,
        titleSpacing: 24,
        title: TituloPestana(
          'Catálogo',
          subtitulo: switch (ref.watch(_todosMaterialesProvider).value?.length) {
            null || 0 => 'Tus vidrios, espejos y accesorios',
            1 => '1 producto',
            final n => '$n productos',
          },
        ),
        actions: [
          if (esAdmin)
            BotonIcono(
              key: const Key('catalogo_agregar'),
              destacado: true,
              icono: Iconos.mas,
              tooltip: _seccion == 0 ? 'Agregar producto' : 'Agregar accesorio',
              onPressed: () =>
                  context.push(_seccion == 0 ? Rutas.materialEditar('nuevo') : Rutas.accesorioEditar('nuevo')),
            ),
          const SizedBox(width: 14),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.margen, 4, AppTheme.margen, 10),
            child: BarraBusqueda(
              key: const Key('catalogo_buscar'),
              pista: 'Buscar vidrio o accesorio',
              onChanged: (v) => setState(() => _consulta = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppTheme.margen),
            child: Selector<int>(
              opciones: const {0: 'Vidrios', 1: 'Accesorios'},
              valor: _seccion,
              alCambiar: (v) => setState(() => _seccion = v),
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
    icono: Iconos.ventana,
    titulo: 'Tu catálogo está listo para llenarse',
    mensaje: esAdmin
        ? 'Agrega tus vidrios o empieza con el catálogo de ejemplo.'
        : 'El administrador todavía no carga productos.',
    accion: esAdmin
        ? FilledButton.icon(
            onPressed: _cargarEjemplo,
            icon: const Icon(Iconos.agregarLista),
            label: const Text('Cargar catálogo de ejemplo'),
          )
        : null,
  );

  Widget _chips(List<MaterialCatalogo> todos) {
    final tipos = {for (final m in todos) TipoVisual.de(m)}.toList()..sort((a, b) => a.index.compareTo(b.index));
    Widget chip(String? valor, String texto, {IconData? icono}) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        avatar: icono == null ? null : Icon(icono, size: 18),
        label: Text(texto),
        selected: _filtro == valor,
        onSelected: (_) => setState(() => _filtro = valor),
      ),
    );
    return SizedBox(
      height: 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppTheme.margen, 10, 8, 4),
        children: [
          chip(null, 'Todos'),
          chip(_favoritos, 'Favoritos', icono: Iconos.favoritoLleno),
          for (final t in tipos) chip(t.name, t.etiqueta),
        ],
      ),
    );
  }

  Widget _vidrios(bool esAdmin) {
    final favoritos = ref.watch(favoritosProvider);
    return ref
        .watch(_todosMaterialesProvider)
        .when(
          loading: () => const GridEsqueleto(),
          error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
          data: (todos) {
            if (todos.isEmpty) return _vacioCatalogo(esAdmin);
            final lista = filtrarCatalogo(
              todos,
              consulta: _consulta,
              filtro: _filtro,
              favoritos: favoritos,
              incluirInactivos: esAdmin,
            );
            return Column(
              children: [
                _chips(todos.where((m) => esAdmin || m.activo).toList()),
                Expanded(
                  child: lista.isEmpty
                      ? EstadoVacio(
                          icono: _filtro == _favoritos ? Iconos.favoritoLleno : Iconos.sinResultados,
                          titulo: _filtro == _favoritos ? 'Aún no tienes favoritos' : 'Nada coincide con tu búsqueda',
                          mensaje: _filtro == _favoritos
                              ? 'Toca el corazón de un producto para tenerlo a la mano.'
                              : 'Prueba con otra palabra o quita el filtro.',
                        )
                      : LayoutBuilder(
                          builder: (context, caja) {
                            final columnas = (caja.maxWidth / 190).floor().clamp(2, 6);
                            return GridView.builder(
                              padding: EdgeInsets.fromLTRB(
                                AppTheme.margen,
                                6,
                                AppTheme.margen,
                                Espacios.finalDeLista(context, extra: 24),
                              ),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columnas,
                                mainAxisSpacing: AppTheme.hueco,
                                crossAxisSpacing: AppTheme.hueco,
                                childAspectRatio: 0.74 / (1 + (Espacios.escala(context) - 1) * 0.5),
                              ),
                              itemCount: lista.length,
                              itemBuilder: (context, i) => EntradaEscalonada(
                                indice: i,
                                child: TarjetaProducto(material: lista[i]),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        );
  }

  Widget _accesorios(bool esAdmin) {
    return ref
        .watch(_todosAccesoriosProvider)
        .when(
          loading: () => const ListaEsqueleto(),
          error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
          data: (todos) {
            if (todos.isEmpty) return _vacioCatalogo(esAdmin);
            final q = Validadores.normalizar(_consulta);
            final lista = todos
                .where((a) => (esAdmin || a.activo) && Validadores.normalizar('${a.nombre} ${a.categoria}').contains(q))
                .toList();
            if (lista.isEmpty) {
              return const EstadoVacio(icono: Iconos.sinResultados, titulo: 'Nada coincide con tu búsqueda');
            }
            final t = Theme.of(context).textTheme;
            final k = Showroom.of(context);
            return ListView(
              padding: EdgeInsets.fromLTRB(
                AppTheme.margen,
                14,
                AppTheme.margen,
                Espacios.finalDeLista(context, extra: 24),
              ),
              children: [
                HojaFilas(
                  sangria: 84,
                  hijos: [
                    for (final a in lista)
                      Opacity(
                        opacity: a.activo ? 1 : 0.55,
                        child: ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(12, 2, 16, 2),
                          horizontalTitleGap: 12,
                          onTap: esAdmin ? () => context.push(Rutas.accesorioEditar(a.id)) : null,
                          leading: MuestraAccesorio(a),
                          title: Text(a.nombre),
                          subtitle: Text('${a.categoria}${a.activo ? '' : ', inactivo'}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(Dinero.formatear(a.precioCentavos), style: t.titleMedium),
                              Text('por ${a.unidad.etiqueta}', style: t.bodySmall?.copyWith(color: k.tenue)),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        );
  }
}

/// Producto en la cuadrícula del catálogo.
class TarjetaProducto extends ConsumerWidget {
  const TarjetaProducto({super.key, required this.material});
  final MaterialCatalogo material;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = material;
    final favorito = ref.watch(favoritosProvider).contains(m.id);
    return Opacity(
      opacity: m.activo ? 1 : 0.55,
      child: Semantics(
        button: true,
        child: Hoja(
          padding: EdgeInsets.zero,
          onTap: () => context.push(Rutas.producto(m.id)),
          child: HojaProducto(
            material: m,
            nombre: m.nombre,
            detalle: [
              TipoVisual.de(m).etiqueta,
              if (m.grosorMm > 0) '${Numero.corto(m.grosorMm)} mm',
              if (!m.activo) 'inactivo',
            ].join(', '),
            precio: Dinero.formatear(m.precioCentavos),
            unidad: m.unidad.etiqueta,
            esquina: BotonFavorito(id: m.id, favorito: favorito, compacto: true),
          ),
        ),
      ),
    );
  }
}

/// Corazón de favorito con animación de rebote.
class BotonFavorito extends ConsumerWidget {
  const BotonFavorito({super.key, required this.id, required this.favorito, this.compacto = false});
  final String id;
  final bool favorito;
  final bool compacto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = Showroom.of(context);
    return IconButton(
      key: Key('favorito_$id'),
      tooltip: favorito ? 'Quitar de favoritos' : 'Agregar a favoritos',
      onPressed: () => ref.read(favoritosProvider.notifier).alternar(id),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, a) => ScaleTransition(
          scale: Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.elasticOut)),
          child: child,
        ),
        child: Icon(
          favorito ? Iconos.favoritoLleno : Iconos.favorito,
          key: ValueKey(favorito),
          size: compacto ? 19 : 22,
          color: favorito ? k.peligro.canto : (compacto ? k.tenue : k.tinta),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/moderno.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/inventario_repositorio.dart';
import '../domain/inventario.dart';

/// Inventario del taller: hojas de vidrio, perfiles, herrajes e insumos, con
/// alerta de lo que está por agotarse y pedido al proveedor.
class InventarioPantalla extends ConsumerStatefulWidget {
  const InventarioPantalla({super.key});

  @override
  ConsumerState<InventarioPantalla> createState() => _InventarioState();
}

class _InventarioState extends ConsumerState<InventarioPantalla> {
  CategoriaInventario? _categoria;

  Future<void> _hacer(Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Future<void> _ajustar(ArticuloInventario a) async {
    final ctrl = TextEditingController();
    final motivo = TextEditingController();
    final delta = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(a.nombre),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Hay ${a.existencia}'),
          const SizedBox(height: 8),
          TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(
              labelText: 'Cantidad',
              helperText: 'Positiva si entró material, negativa si se usó',
            ),
          ),
          TextField(
            controller: motivo,
            decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.replaceAll(',', '.').trim());
              if (v != null && v != 0) Navigator.pop(ctx, v);
            },
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    final m = motivo.text;
    ctrl.dispose();
    motivo.dispose();
    if (delta != null) {
      await _hacer(() => ref.read(inventarioRepositorioProvider).ajustar(a, delta, motivo: m));
    }
  }

  Future<void> _editar([ArticuloInventario? a]) async {
    final r = await showModalBottomSheet<ArticuloInventario>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormArticulo(original: a),
    );
    if (r != null) await _hacer(() => ref.read(inventarioRepositorioProvider).guardar(r));
  }

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(inventarioProvider);
    final todos = asincrono.value ?? const <ArticuloInventario>[];
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final lista = todos.where((a) => _categoria == null || a.categoria == _categoria).toList();
    final alertas = todos.where((a) => a.porAgotarse || a.agotado).length;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          if (alertas > 0)
            IconButton(
              tooltip: 'Pedido al proveedor',
              onPressed: () => SharePlus.instance.share(ShareParams(
                  text: ArticuloInventario.pedidoProveedor(todos, negocio: negocio))),
              icon: const Icon(Icons.local_shipping_rounded),
            ),
        ],
      ),
      floatingActionButton: esAdmin
          ? BotonFlotante(
              heroTag: 'fab_inventario',
              icono: Icons.add_rounded,
              texto: 'Agregar',
              onPressed: () => _editar(),
            )
          : null,
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 96)), children: [
                EncabezadoHero(
                  icono: Icons.inventory_2_rounded,
                  titulo: 'Inventario',
                  subtitulo: 'Hojas de vidrio, perfiles y herrajes',
                  datos: [
                    DatoHero('${todos.length}', 'Artículos', icono: Icons.category_rounded),
                    DatoHero('$alertas', 'Por agotarse', icono: Icons.warning_amber_rounded),
                  ],
                ),
                const SizedBox(height: 12),
                if (alertas > 0)
                  GlassCard(
                    child: Row(children: [
                      Icon(Icons.warning_amber_rounded, color: k.advertencia.contenido),
                      const SizedBox(width: 10),
                      Expanded(child: Text('$alertas material(es) por agotarse. '
                          'Toca el camión para mandar el pedido al proveedor.')),
                    ]),
                  ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: const Text('Todo'),
                        selected: _categoria == null,
                        onSelected: (_) => setState(() => _categoria = null),
                      ),
                    ),
                    for (final cat in CategoriaInventario.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat.etiqueta),
                          selected: _categoria == cat,
                          onSelected: (_) => setState(() => _categoria = cat),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 10),
                if (asincrono.isLoading && todos.isEmpty) const ListaEsqueleto(filas: 4),
                if (!asincrono.isLoading && lista.isEmpty)
                  EstadoVacio(
                    icono: Icons.inventory_2_rounded,
                    titulo: 'Sin materiales',
                    mensaje: esAdmin
                        ? 'Agrega tus hojas de vidrio, perfiles y herrajes para saber qué tienes.'
                        : 'El administrador todavía no registra materiales.',
                  ),
                for (var i = 0; i < lista.length; i++)
                  EntradaEscalonada(
                    indice: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        key: Key('inv_${lista[i].id}'),
                        onTap: esAdmin ? () => _editar(lista[i]) : null,
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(lista[i].nombre, style: t.titleSmall),
                              Text(
                                lista[i].agotado
                                    ? 'Agotado'
                                    : lista[i].porAgotarse
                                        ? 'Por agotarse (mínimo ${ArticuloInventario.numero(lista[i].minimo)})'
                                        : lista[i].categoria.etiqueta,
                                style: t.bodySmall?.copyWith(
                                  color: lista[i].agotado
                                      ? k.peligro.contenido
                                      : lista[i].porAgotarse
                                          ? k.advertencia.contenido
                                          : c.onSurfaceVariant,
                                ),
                              ),
                            ]),
                          ),
                          IconButton(
                            tooltip: 'Restar 1',
                            onPressed: () => _hacer(() =>
                                ref.read(inventarioRepositorioProvider).ajustar(lista[i], -1)),
                            icon: const Icon(Icons.remove_circle_outline_rounded),
                          ),
                          InkWell(
                            onTap: () => _ajustar(lista[i]),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                              child: Text(lista[i].existencia, style: t.titleMedium),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Sumar 1',
                            onPressed: () => _hacer(() =>
                                ref.read(inventarioRepositorioProvider).ajustar(lista[i], 1)),
                            icon: const Icon(Icons.add_circle_outline_rounded),
                          ),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormArticulo extends ConsumerStatefulWidget {
  const _FormArticulo({this.original});
  final ArticuloInventario? original;

  @override
  ConsumerState<_FormArticulo> createState() => _FormArticuloState();
}

class _FormArticuloState extends ConsumerState<_FormArticulo> {
  late final _nombre = TextEditingController(text: widget.original?.nombre ?? '');
  late final _unidad = TextEditingController(text: widget.original?.unidad ?? '');
  late final _cantidad = TextEditingController(
      text: widget.original == null ? '' : ArticuloInventario.numero(widget.original!.cantidad));
  late final _minimo = TextEditingController(
      text: widget.original == null ? '' : ArticuloInventario.numero(widget.original!.minimo));
  late CategoriaInventario _categoria = widget.original?.categoria ?? CategoriaInventario.vidrio;
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    for (final c in [_nombre, _unidad, _cantidad, _minimo]) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(String s) => double.tryParse(s.replaceAll(',', '.').trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final o = widget.original;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(o == null ? 'Nuevo material' : 'Editar material', style: t.titleLarge),
            const SizedBox(height: 12),
            DropdownButtonFormField<CategoriaInventario>(
              initialValue: _categoria,
              decoration: const InputDecoration(labelText: 'Categoría'),
              items: [
                for (final c in CategoriaInventario.values)
                  DropdownMenuItem(value: c, child: Text(c.etiqueta)),
              ],
              onChanged: (v) => setState(() => _categoria = v ?? _categoria),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nombre,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Nombre *', hintText: 'Ej. Claro 6 mm 180×260, Perfil 2" natural'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el nombre' : null,
            ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _cantidad,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Existencia'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _unidad,
                  decoration: InputDecoration(labelText: 'Unidad', hintText: _categoria.unidadSugerida),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            TextFormField(
              controller: _minimo,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Avisarme cuando queden',
                helperText: 'Cantidad mínima antes de volver a pedir',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                if (!(_form.currentState?.validate() ?? false)) return;
                Navigator.pop(
                  context,
                  ArticuloInventario(
                    id: o?.id ?? '',
                    nombre: _nombre.text,
                    categoria: _categoria,
                    unidad: _unidad.text.trim().isEmpty ? _categoria.unidadSugerida : _unidad.text,
                    cantidad: _num(_cantidad.text),
                    minimo: _num(_minimo.text).clamp(0, double.infinity).toDouble(),
                    notas: o?.notas ?? '',
                  ),
                );
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('Guardar'),
            ),
            if (o != null)
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                onPressed: () async {
                  final ok = await Avisos.confirmar(context,
                      titulo: 'Eliminar material',
                      mensaje: 'Se borra "${o.nombre}" del inventario.',
                      aceptar: 'Eliminar',
                      destructivo: true);
                  if (!ok || !context.mounted) return;
                  try {
                    await ref.read(inventarioRepositorioProvider).eliminar(o);
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                  }
                },
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Eliminar'),
              ),
          ]),
        ),
      ),
    );
  }
}

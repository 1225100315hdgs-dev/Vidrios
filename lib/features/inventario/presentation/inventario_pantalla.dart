import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/limites.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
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
    final r = await showDialog<(double, String)>(context: context, builder: (_) => _DialogoAjuste(a));
    if (r == null || !mounted) return;
    await _hacer(() => ref.read(inventarioRepositorioProvider).ajustar(a, r.$1, motivo: r.$2));
  }

  Future<void> _editar([ArticuloInventario? a]) async {
    final r = await showModalBottomSheet<ArticuloInventario>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FormArticulo(original: a),
    );
    if (r == null || !mounted) return;
    await _hacer(() => ref.read(inventarioRepositorioProvider).guardar(r));
  }

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(inventarioProvider);
    final todos = asincrono.value ?? const <ArticuloInventario>[];
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final lista = todos.where((a) => _categoria == null || a.categoria == _categoria).toList();
    final alertas = todos.where((a) => a.porAgotarse || a.agotado).length;
    final k = Showroom.of(context);

    void pedir() =>
        SharePlus.instance.share(ShareParams(text: ArticuloInventario.pedidoProveedor(todos, negocio: negocio)));
    final repo = ref.read(inventarioRepositorioProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        actions: [
          if (alertas > 0)
            IconButton(tooltip: 'Pedido al proveedor', onPressed: pedir, icon: const Icon(Iconos.camion)),
        ],
      ),
      floatingActionButton: esAdmin
          ? BotonFlotante(heroTag: 'fab_inventario', icono: Iconos.mas, texto: 'Agregar', onPressed: () => _editar())
          : null,
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 96)),
              children: [
                if (alertas > 0)
                  Nota(
                    alertas == 1 ? 'Un material está por agotarse.' : '$alertas materiales están por agotarse.',
                    tono: k.advertencia,
                    icono: Iconos.aviso,
                    margen: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    accion: FilledButton(onPressed: pedir, child: const Text('Mandar pedido al proveedor')),
                  ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text('Todo ${todos.length}'),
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
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (asincrono.isLoading && todos.isEmpty) const SizedBox(height: 420, child: ListaEsqueleto(filas: 4)),
                if (!asincrono.isLoading && lista.isEmpty)
                  EstadoVacio(
                    icono: Iconos.paquete,
                    titulo: 'Sin materiales',
                    mensaje: esAdmin
                        ? 'Agrega tus hojas de vidrio, perfiles y herrajes para saber qué tienes.'
                        : 'El administrador todavía no registra materiales.',
                  ),
                for (final cat in CategoriaInventario.values)
                  if (lista.where((a) => a.categoria == cat).toList() case final grupo when grupo.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Seccion(
                        titulo: cat.etiqueta,
                        child: HojaFilas(
                          sangria: 16,
                          hijos: [
                            for (final a in grupo)
                              _FilaArticulo(
                                a,
                                alEditar: esAdmin ? () => _editar(a) : null,
                                alAjustar: () => _ajustar(a),
                                alSumar: (n) => _hacer(() => repo.ajustar(a, n)),
                              ),
                          ],
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Un material: su nombre, si se está acabando y cuánto hay, con botones para
/// sumar o restar uno.
class _FilaArticulo extends StatelessWidget {
  const _FilaArticulo(this.a, {required this.alEditar, required this.alAjustar, required this.alSumar});

  final ArticuloInventario a;
  final VoidCallback? alEditar;
  final VoidCallback alAjustar;
  final ValueChanged<double> alSumar;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            key: Key('inv_${a.id}'),
            onTap: alEditar,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 13, 8, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.nombre, style: t.titleSmall),
                  if (a.agotado || a.porAgotarse)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: PuntoEstado((a.agotado ? k.peligro : k.advertencia).canto),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              a.agotado ? 'Agotado' : 'Por agotarse (mínimo ${ArticuloInventario.numero(a.minimo)})',
                              style: t.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Restar 1',
          // No hay existencias negativas: si queda media hoja, resta esa media.
          onPressed: a.cantidad <= 0 ? null : () => alSumar(a.cantidad < 1 ? -a.cantidad : -1),
          icon: const Icon(Iconos.menos, size: 19),
        ),
        InkWell(
          onTap: alAjustar,
          borderRadius: BorderRadius.circular(AppTheme.radioChico),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 46, minHeight: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(ArticuloInventario.numero(a.cantidad), style: t.titleLarge?.copyWith(height: 1.1)),
                Text(a.unidad, style: t.labelSmall?.copyWith(color: k.tenue, height: 1.2)),
              ],
            ),
          ),
        ),
        IconButton(tooltip: 'Sumar 1', onPressed: () => alSumar(1), icon: const Icon(Iconos.mas, size: 19)),
        const SizedBox(width: 6),
      ],
    );
  }
}

/// Entró o se usó material: la cantidad siempre se escribe en positivo (no
/// todos los teclados de números traen el signo «-»).
class _DialogoAjuste extends StatefulWidget {
  const _DialogoAjuste(this.a);
  final ArticuloInventario a;

  @override
  State<_DialogoAjuste> createState() => _DialogoAjusteState();
}

class _DialogoAjusteState extends State<_DialogoAjuste> {
  final _cantidad = TextEditingController();
  final _motivo = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _entro = true;

  @override
  void dispose() {
    _cantidad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  String? _validar(String? v) {
    final n = Numero.desdeTexto(v);
    if (n == null || n <= 0) return 'Escribe cuántas ${widget.a.unidad}';
    if (!_entro && n > widget.a.cantidad) return 'Solo hay ${widget.a.existencia}';
    return null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.a.nombre),
    content: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Hay ${widget.a.existencia}'),
          const SizedBox(height: 14),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Entró')),
              ButtonSegment(value: false, label: Text('Se usó')),
            ],
            selected: {_entro},
            onSelectionChanged: (s) => setState(() => _entro = s.first),
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('ajuste_cantidad'),
            controller: _cantidad,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Cantidad', suffixText: widget.a.unidad),
            validator: _validar,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _motivo,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Motivo (opcional)'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      FilledButton(
        key: const Key('ajuste_aplicar'),
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          final n = Numero.desdeTexto(_cantidad.text)!;
          Navigator.pop(context, (_entro ? n : -n, _motivo.text.trim()));
        },
        child: const Text('Aplicar'),
      ),
    ],
  );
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
    text: widget.original == null ? '' : ArticuloInventario.numero(widget.original!.cantidad),
  );
  late final _minimo = TextEditingController(
    text: widget.original == null ? '' : ArticuloInventario.numero(widget.original!.minimo),
  );
  late CategoriaInventario _categoria = widget.original?.categoria ?? CategoriaInventario.vidrio;
  final _form = GlobalKey<FormState>();

  @override
  void dispose() {
    for (final c in [_nombre, _unidad, _cantidad, _minimo]) {
      c.dispose();
    }
    super.dispose();
  }

  double _num(String s) => Numero.desdeTexto(s) ?? 0;

  /// Vacío cuenta como cero; lo que no se entiende se dice, no se guarda en 0.
  String? _validarNumero(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = Numero.desdeTexto(v);
    return n == null || n < 0 ? 'Escribe un número de 0 o más' : null;
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.original;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(o == null ? 'Nuevo material' : 'Editar material', style: t.titleLarge),
              const SizedBox(height: 16),
              DropdownButtonFormField<CategoriaInventario>(
                isExpanded: true,
                borderRadius: BorderRadius.circular(AppTheme.radio),
                initialValue: _categoria,
                decoration: const InputDecoration(labelText: 'Categoría'),
                items: [
                  for (final c in CategoriaInventario.values) DropdownMenuItem(value: c, child: Text(c.etiqueta)),
                ],
                onChanged: (v) => setState(() => _categoria = v ?? _categoria),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _nombre,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: hasta(120),
                decoration: const InputDecoration(
                  labelText: 'Nombre *',
                  hintText: 'Ej. Claro 6 mm 180×260, Perfil 2" natural',
                ),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe el nombre' : null,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _cantidad,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Existencia'),
                      validator: _validarNumero,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _unidad,
                      inputFormatters: hasta(20),
                      decoration: InputDecoration(labelText: 'Unidad', hintText: _categoria.unidadSugerida),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _minimo,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Avisarme cuando queden',
                  helperText: 'Cantidad mínima antes de volver a pedir',
                ),
                validator: _validarNumero,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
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
                icono: Iconos.guardar,
                texto: 'Guardar',
              ),
              if (o != null)
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  onPressed: () async {
                    final ok = await Avisos.confirmar(
                      context,
                      titulo: 'Eliminar material',
                      mensaje: 'Se borra "${o.nombre}" del inventario.',
                      aceptar: 'Eliminar',
                      destructivo: true,
                    );
                    if (!ok || !context.mounted) return;
                    try {
                      await ref.read(inventarioRepositorioProvider).eliminar(o);
                      if (context.mounted) Navigator.pop(context);
                    } catch (e) {
                      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
                    }
                  },
                  icon: const Icon(Iconos.borrar),
                  label: const Text('Eliminar'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

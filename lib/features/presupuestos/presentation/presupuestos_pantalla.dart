import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/selector.dart';
import '../../clientes/presentation/clientes_pantalla.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/presupuesto.dart';
import 'tarjeta_cotizacion.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../pagos/presentation/cobro_widgets.dart';

/// Filtro del historial (puro, probado en test/features/presupuestos_test.dart).
class FiltroPresupuestos {
  const FiltroPresupuestos({this.consulta = '', this.estado, this.desde, this.hasta, this.clienteId});

  final String consulta;
  final EstadoPresupuesto? estado;
  final DateTime? desde;
  final DateTime? hasta;

  /// Solo las cotizaciones de este cliente.
  final String? clienteId;

  bool cumple(Presupuesto p, [DateTime? ahora]) {
    if (estado != null && p.estadoEfectivo(ahora) != estado) return false;
    if (clienteId != null && p.clienteId != clienteId) return false;
    if (desde != null && p.fecha.isBefore(DateTime(desde!.year, desde!.month, desde!.day))) {
      return false;
    }
    if (hasta != null && p.fecha.isAfter(DateTime(hasta!.year, hasta!.month, hasta!.day, 23, 59, 59))) {
      return false;
    }
    final q = Validadores.normalizar(consulta);
    return q.isEmpty ||
        Validadores.normalizar(p.folio).contains(q) ||
        Validadores.normalizar(p.clienteNombre).contains(q);
  }

  List<Presupuesto> aplicar(List<Presupuesto> l, [DateTime? ahora]) => l.where((p) => cumple(p, ahora)).toList();
}

/// Sección "Cotizaciones": el historial y los clientes, que se cambian con el
/// selector de arriba o deslizando.
class PresupuestosPantalla extends StatefulWidget {
  const PresupuestosPantalla({super.key, this.vista});

  /// 'clientes' abre directo la pestaña de clientes.
  final String? vista;

  @override
  State<PresupuestosPantalla> createState() => _PresupuestosPantallaState();
}

class _PresupuestosPantallaState extends State<PresupuestosPantalla> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.vista == 'clientes' ? 1 : 0,
  );
  final _historial = GlobalKey<HistorialEstado>();
  final _clientes = GlobalKey<ClientesEstado>();

  @override
  void didUpdateWidget(PresupuestosPantalla old) {
    super.didUpdateWidget(old);
    if (old.vista != widget.vista) {
      _tabs.animateTo(widget.vista == 'clientes' ? 1 : 0);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _tabs,
    builder: (context, _) {
      final enClientes = _tabs.index == 1;
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          toolbarHeight: 66,
          titleSpacing: 24,
          title: const TituloPestana('Cotizaciones'),
          actions: [
            BotonIcono(
              key: const Key('cotizaciones_buscar'),
              icono: Iconos.buscar,
              tooltip: enClientes ? 'Buscar cliente' : 'Buscar cotización',
              onPressed: () =>
                  enClientes ? _clientes.currentState?.alternarBusqueda() : _historial.currentState?.alternarBusqueda(),
            ),
            const SizedBox(width: 4),
            if (enClientes)
              BotonIcono(
                key: const Key('cliente_nuevo'),
                tooltip: 'Nuevo cliente',
                destacado: true,
                icono: Iconos.agregarPersona,
                onPressed: () => context.push(Rutas.clienteNuevo),
              )
            else
              BotonIcono(
                key: const Key('cotizaciones_filtros'),
                icono: Iconos.ajustar,
                tooltip: 'Filtrar por fecha o cliente',
                onPressed: () => _historial.currentState?.abrirFiltros(),
              ),
            const SizedBox(width: 14),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(Selector.alto + 10),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 10),
              child: Selector<int>(
                opciones: const {0: 'Cotizaciones', 1: 'Clientes'},
                valor: _tabs.index,
                alCambiar: _tabs.animateTo,
              ),
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabs,
          children: [
            HistorialCotizaciones(key: _historial),
            ClientesPantalla(key: _clientes),
          ],
        ),
      );
    },
  );
}

/// Historial con búsqueda y filtros por estado, fecha y cliente.
class HistorialCotizaciones extends ConsumerStatefulWidget {
  const HistorialCotizaciones({super.key});

  @override
  ConsumerState<HistorialCotizaciones> createState() => HistorialEstado();
}

class HistorialEstado extends ConsumerState<HistorialCotizaciones> {
  String _consulta = '';
  bool _buscando = false;
  EstadoPresupuesto? _estado;
  DateTimeRange? _rango;
  ({String id, String nombre})? _cliente;

  /// Muestra o quita el campo de búsqueda (lo llama el botón del título).
  void alternarBusqueda() => setState(() {
    _buscando = !_buscando;
    if (!_buscando) _consulta = '';
  });

  Future<void> _elegirRango() async {
    final hoy = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(hoy.year - 5),
      lastDate: DateTime(hoy.year + 1),
      initialDateRange: _rango,
    );
    if (r != null) setState(() => _rango = r);
  }

  /// Fecha o cliente, en una hoja que sube desde abajo.
  Future<void> abrirFiltros() async {
    final todos = ref.read(presupuestosProvider).value ?? const <Presupuesto>[];
    final k = Showroom.of(context);
    final r = await showModalBottomSheet<String>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TituloSeccion('Filtrar'),
              const SizedBox(height: 10),
              HojaFilas(
                hijos: [
                  ListTile(
                    leading: const Icon(Iconos.fechas),
                    title: const Text('Por fecha'),
                    subtitle: _rango == null ? null : Text(_textoRango),
                    trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
                    onTap: () => Navigator.pop(ctx, 'fecha'),
                  ),
                  ListTile(
                    leading: const Icon(Iconos.buscarPersona),
                    title: const Text('Por cliente'),
                    subtitle: _cliente == null ? null : Text(_cliente!.nombre),
                    trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
                    onTap: () => Navigator.pop(ctx, 'cliente'),
                  ),
                  if (_rango != null || _cliente != null || _estado != null)
                    ListTile(
                      leading: const Icon(Iconos.sinFiltro),
                      title: const Text('Quitar filtros'),
                      onTap: () => Navigator.pop(ctx, 'quitar'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (r) {
      case 'fecha':
        await _elegirRango();
      case 'cliente':
        await _elegirCliente(todos);
      case 'quitar':
        setState(() {
          _rango = null;
          _cliente = null;
          _estado = null;
        });
    }
  }

  String get _textoRango => '${Fechas.cercana(_rango!.start)} a ${Fechas.cercana(_rango!.end)}';

  /// Clientes que aparecen en las cotizaciones (sin consultar otra colección).
  Future<void> _elegirCliente(List<Presupuesto> todos) async {
    final clientes = <String, String>{
      for (final p in todos)
        if (p.clienteId.isNotEmpty) p.clienteId: p.clienteNombre,
    }.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    final r = await showModalBottomSheet<MapEntry<String, String>>(
      useRootNavigator: true,
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 16),
            children: [
              const TituloSeccion('Filtrar por cliente'),
              const SizedBox(height: 10),
              HojaFilas(
                sangria: 72,
                hijos: [
                  for (final c in clientes)
                    ListTile(
                      leading: AvatarIniciales(c.value, tamano: 42),
                      title: Text(c.value),
                      onTap: () => Navigator.pop(ctx, c),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (r != null) setState(() => _cliente = (id: r.key, nombre: r.value));
  }

  Widget _chips(List<Presupuesto> todos) {
    final ahora = DateTime.now();
    final k = Showroom.of(context);
    final cuentas = <EstadoPresupuesto, int>{};
    for (final p in todos) {
      final e = p.estadoEfectivo(ahora);
      cuentas[e] = (cuentas[e] ?? 0) + 1;
    }
    Widget separado(Widget w) => Padding(padding: const EdgeInsets.only(right: 8), child: w);
    return SizedBox(
      height: 50 * Espacios.escala(context).clamp(1.0, 1.4),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, 8, 10),
        children: [
          separado(
            _Pildora(
              texto: 'Todas',
              cuenta: todos.length,
              activa: _estado == null,
              alTocar: () => setState(() => _estado = null),
            ),
          ),
          // Lo que se filtró por fecha o cliente queda a la vista.
          if (_rango != null)
            separado(
              InputChip(
                avatar: const Icon(Iconos.fechas, size: 17),
                label: Text(_textoRango),
                onPressed: _elegirRango,
                onDeleted: () => setState(() => _rango = null),
                deleteIcon: const Icon(Iconos.cerrar, size: 16),
              ),
            ),
          if (_cliente != null)
            separado(
              InputChip(
                avatar: const Icon(Iconos.persona, size: 17),
                label: Text(_cliente!.nombre),
                onPressed: () => _elegirCliente(todos),
                onDeleted: () => setState(() => _cliente = null),
                deleteIcon: const Icon(Iconos.cerrar, size: 16),
              ),
            ),
          // Solo los estados que tienen cotizaciones (o el elegido).
          for (final e in EstadoPresupuesto.values)
            if ((cuentas[e] ?? 0) > 0 || _estado == e)
              separado(
                _Pildora(
                  texto: e.etiqueta,
                  cuenta: cuentas[e] ?? 0,
                  activa: _estado == e,
                  punto: PiezasCotizacion.canto(e, k),
                  alTocar: () => setState(() => _estado = _estado == e ? null : e),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtro = FiltroPresupuestos(
      consulta: _consulta,
      estado: _estado,
      desde: _rango?.start,
      hasta: _rango?.end,
      clienteId: _cliente?.id,
    );
    final todos = ref.watch(presupuestosProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: !_buscando
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 10),
                    child: BarraBusqueda(
                      key: const Key('presupuestos_buscar'),
                      pista: 'Folio o cliente',
                      autofocus: true,
                      onChanged: (v) => setState(() => _consulta = v),
                    ),
                  ),
          ),
          _chips(todos.value ?? const []),
          Expanded(
            child: todos.when(
              loading: () => const ListaEsqueleto(),
              error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
              data: (todos) {
                if (todos.isEmpty) {
                  return EstadoVacio(
                    icono: Iconos.cotizacion,
                    titulo: 'Aún no tienes presupuestos. ¡Crea el primero!',
                    mensaje: 'Aquí verás cada cotización con su pieza, su total y en qué va.',
                    accion: PrimaryButton(
                      expandido: false,
                      onPressed: () => context.push(Rutas.presupuestoNuevo),
                      icono: Iconos.mas,
                      texto: 'Nueva cotización',
                    ),
                  );
                }
                final lista = filtro.aplicar(todos);
                if (lista.isEmpty) {
                  return const EstadoVacio(
                    icono: Iconos.sinFiltro,
                    titulo: 'Ninguna cotización con estos filtros',
                    mensaje: 'Quita algún filtro para ver más resultados.',
                  );
                }
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    AppTheme.margen,
                    2,
                    AppTheme.margen,
                    Espacios.finalDeLista(context, extra: 24),
                  ),
                  itemCount: lista.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppTheme.hueco),
                  itemBuilder: (context, i) => _Fila(lista[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Píldora de filtro con su número (Todas 12, Enviada 4…) y el color del
/// estado.
class _Pildora extends StatelessWidget {
  const _Pildora({required this.texto, required this.cuenta, required this.activa, required this.alTocar, this.punto});

  final String texto;
  final int cuenta;
  final bool activa;
  final VoidCallback alTocar;
  final Color? punto;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final color = activa ? k.sobreAccion : k.tinta;
    return Semantics(
      selected: activa,
      button: true,
      label: '$texto, $cuenta',
      excludeSemantics: true,
      child: Material(
        color: activa ? k.accion : k.relleno,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('filtro_$texto'),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (punto != null) ...[PuntoEstado(punto!, tam: 7), const SizedBox(width: 8)],
                Text(
                  '$texto $cuenta',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una cotización de la lista: al abrirla, su pieza crece hasta el detalle.
class _Fila extends ConsumerWidget {
  const _Fila(this.p);
  final Presupuesto p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El pago se refleja aquí en cuanto el cliente avisa o se confirma.
    final pago = SituacionPago.de(ref.watch(pagoEnListaProvider(p.id)));
    return TarjetaCotizacion(
      p,
      volar: true,
      nota: pago == null ? null : EtiquetaPago(pago),
      onTap: () => context.push(Rutas.presupuesto(p.id)),
    );
  }
}

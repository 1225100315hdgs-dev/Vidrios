import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../clientes/presentation/clientes_pantalla.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/presupuesto.dart';
import 'estado_chip.dart';

/// Filtro del historial (puro, probado en test/features/presupuestos_test.dart).
class FiltroPresupuestos {
  const FiltroPresupuestos({
    this.consulta = '',
    this.estado,
    this.desde,
    this.hasta,
    this.clienteId,
  });

  final String consulta;
  final EstadoPresupuesto? estado;
  final DateTime? desde;
  final DateTime? hasta;

  /// Solo las cotizaciones de este cliente.
  final String? clienteId;

  bool cumple(Presupuesto p, [DateTime? ahora]) {
    if (estado != null && p.estadoEfectivo(ahora) != estado) return false;
    if (clienteId != null && p.clienteId != clienteId) return false;
    if (desde != null &&
        p.fecha.isBefore(DateTime(desde!.year, desde!.month, desde!.day))) {
      return false;
    }
    if (hasta != null &&
        p.fecha.isAfter(DateTime(hasta!.year, hasta!.month, hasta!.day, 23, 59, 59))) {
      return false;
    }
    final q = Validadores.normalizar(consulta);
    return q.isEmpty ||
        Validadores.normalizar(p.folio).contains(q) ||
        Validadores.normalizar(p.clienteNombre).contains(q);
  }

  List<Presupuesto> aplicar(List<Presupuesto> l, [DateTime? ahora]) =>
      l.where((p) => cumple(p, ahora)).toList();
}

/// Sección "Cotizaciones": historial y clientes en dos pestañas superiores.
class PresupuestosPantalla extends StatefulWidget {
  const PresupuestosPantalla({super.key, this.vista});

  /// 'clientes' abre directo la pestaña de clientes.
  final String? vista;

  @override
  State<PresupuestosPantalla> createState() => _PresupuestosPantallaState();
}

class _PresupuestosPantallaState extends State<PresupuestosPantalla>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
      length: 2, vsync: this, initialIndex: widget.vista == 'clientes' ? 1 : 0);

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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        toolbarHeight: 68,
        title: const TituloPestana('Cotizaciones', subtitulo: 'Tus presupuestos y clientes'),
        actions: const [ThemeToggleButton(), SizedBox(width: 4)],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: GlassCard(
              padding: const EdgeInsets.all(4),
              radio: 16,
              child: TabBar(
                controller: _tabs,
                tabs: const [
                  Tab(height: 40, text: 'Cotizaciones'),
                  Tab(height: 40, text: 'Clientes'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: const [HistorialCotizaciones(), ClientesPantalla()],
      ),
    );
  }
}

/// Historial con búsqueda y filtros por fecha, estado y cliente.
class HistorialCotizaciones extends ConsumerStatefulWidget {
  const HistorialCotizaciones({super.key});

  @override
  ConsumerState<HistorialCotizaciones> createState() => _HistorialState();
}

class _HistorialState extends ConsumerState<HistorialCotizaciones> {
  String _consulta = '';
  EstadoPresupuesto? _estado;
  DateTimeRange? _rango;
  ({String id, String nombre})? _cliente;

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

  /// Clientes que aparecen en las cotizaciones (sin consultar otra colección).
  Future<void> _elegirCliente(List<Presupuesto> todos) async {
    final clientes = <String, String>{
      for (final p in todos)
        if (p.clienteId.isNotEmpty) p.clienteId: p.clienteNombre,
    }.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final r = await showModalBottomSheet<MapEntry<String, String>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('Filtrar por cliente',
                    style: Theme.of(ctx).textTheme.titleLarge),
              ),
              for (final c in clientes)
                ListTile(
                  leading: const IconoTintado(Icons.person_rounded),
                  title: Text(c.value),
                  onTap: () => Navigator.pop(ctx, c),
                ),
            ],
          ),
        ),
      ),
    );
    if (r != null) setState(() => _cliente = (id: r.key, nombre: r.value));
  }

  Widget _chips(List<Presupuesto> todos) {
    Widget separado(Widget w) =>
        Padding(padding: const EdgeInsets.only(right: 8), child: w);
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        children: [
          separado(FilterChip(
            avatar: const Icon(Icons.date_range_rounded, size: 18),
            label: Text(_rango == null
                ? 'Fecha'
                : '${Fechas.corta(_rango!.start)} – ${Fechas.corta(_rango!.end)}'),
            selected: _rango != null,
            showCheckmark: false,
            onSelected: (_) => _elegirRango(),
            onDeleted: _rango == null ? null : () => setState(() => _rango = null),
          )),
          separado(FilterChip(
            avatar: const Icon(Icons.person_search_rounded, size: 18),
            label: Text(_cliente?.nombre ?? 'Cliente'),
            selected: _cliente != null,
            showCheckmark: false,
            onSelected: (_) => _elegirCliente(todos),
            onDeleted: _cliente == null ? null : () => setState(() => _cliente = null),
          )),
          separado(ChoiceChip(
            label: const Text('Todas'),
            selected: _estado == null,
            onSelected: (_) => setState(() => _estado = null),
          )),
          for (final e in EstadoPresupuesto.values)
            separado(ChoiceChip(
              avatar: Icon(EstadoChip.icono(e), size: 16),
              label: Text(e.etiqueta),
              selected: _estado == e,
              onSelected: (_) => setState(() => _estado = e),
            )),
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
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final todos = ref.watch(presupuestosProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: Espacios.sobreBarra(context)),
        child: BotonFlotante(
          heroTag: 'fab_presupuesto',
          onPressed: () => context.push(Rutas.presupuestoNuevo),
          icono: Icons.add_rounded,
          texto: 'Nueva cotización',
        ),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: TextField(
            key: const Key('presupuestos_buscar'),
            onChanged: (v) => setState(() => _consulta = v),
            decoration: const InputDecoration(
              hintText: 'Buscar por folio o cliente',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        _chips(todos.value ?? const []),
        Expanded(
          child: todos.when(
            loading: () => const ListaEsqueleto(),
            error: (e, _) =>
                EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
            data: (todos) {
              if (todos.isEmpty) {
                return EstadoVacio(
                  icono: Icons.request_quote_rounded,
                  titulo: 'Aún no tienes presupuestos. ¡Crea el primero!',
                  mensaje: 'En un par de minutos tendrás tu primera cotización en PDF.',
                  accion: FilledButton.icon(
                    onPressed: () => context.push(Rutas.presupuestoNuevo),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Nueva cotización'),
                  ),
                );
              }
              final lista = filtro.aplicar(todos);
              if (lista.isEmpty) {
                return const EstadoVacio(
                    icono: Icons.filter_alt_off_rounded,
                    titulo: 'Ninguna cotización con estos filtros',
                    mensaje: 'Quita algún filtro para ver más resultados.');
              }
              return ListView.separated(
                padding: EdgeInsets.fromLTRB(16, 4, 16, Espacios.finalDeLista(context, extra: 96)),
                itemCount: lista.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) {
                  final p = lista[i];
                  return EntradaEscalonada(
                    indice: i,
                    child: GlassCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () => context.push(Rutas.presupuesto(p.id)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            AvatarIniciales(p.clienteNombre, tamano: 34),
                            const SizedBox(width: 10),
                            Expanded(child: Text(p.folio, style: t.titleSmall)),
                            EstadoChip(p.estadoEfectivo()),
                          ]),
                          const SizedBox(height: 8),
                          Row(children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.clienteNombre,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: t.bodyLarge),
                                  Text('${Fechas.corta(p.fecha)} · ${p.tipoTrabajo.etiqueta}',
                                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                                ],
                              ),
                            ),
                            Text(Dinero.formatear(p.totalCentavos),
                                style: t.titleMedium?.copyWith(
                                    color: c.primary, fontWeight: FontWeight.w800)),
                          ]),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

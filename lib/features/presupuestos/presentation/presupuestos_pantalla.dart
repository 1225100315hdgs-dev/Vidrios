import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../clientes/presentation/clientes_pantalla.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/presupuesto.dart';
import 'casa_cotizacion.dart';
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

/// Sección "Cotizaciones": historial y clientes en dos pestañas superiores.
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
        toolbarHeight: 78,
        title: const TituloPestana('Cotizaciones'),
        actions: const [ThemeToggleButton(), SizedBox(width: 10)],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Bloque(
              padding: const EdgeInsets.all(5),
              radio: 27,
              child: TabBar(
                controller: _tabs,
                tabs: const [
                  Tab(height: 44, text: 'Cotizaciones'),
                  Tab(height: 44, text: 'Clientes'),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(controller: _tabs, children: const [HistorialCotizaciones(), ClientesPantalla()]),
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
    }.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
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
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 10),
                child: Text('Filtrar por cliente', style: Theme.of(ctx).textTheme.headlineSmall),
              ),
              for (final c in clientes)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 22),
                  leading: AvatarIniciales(c.value),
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
    final ahora = DateTime.now();
    final cuentas = <EstadoPresupuesto, int>{};
    for (final p in todos) {
      final e = p.estadoEfectivo(ahora);
      cuentas[e] = (cuentas[e] ?? 0) + 1;
    }
    Widget separado(Widget w) => Padding(padding: const EdgeInsets.only(right: 8), child: w);
    return SizedBox(
      height: 58,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(20, 7, 12, 7),
        children: [
          separado(
            _Pildora(
              texto: 'Todas',
              cuenta: todos.length,
              activa: _estado == null,
              alTocar: () => setState(() => _estado = null),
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
                  luz: CasaCotizacion.luz(e),
                  alTocar: () => setState(() => _estado = _estado == e ? null : e),
                ),
              ),
          separado(
            FilterChip(
              avatar: const Icon(Icons.date_range_rounded, size: 18),
              label: Text(
                _rango == null ? 'Fecha' : '${Fechas.cercana(_rango!.start)} a ${Fechas.cercana(_rango!.end)}',
              ),
              selected: _rango != null,
              onSelected: (_) => _elegirRango(),
              onDeleted: _rango == null ? null : () => setState(() => _rango = null),
            ),
          ),
          separado(
            FilterChip(
              avatar: const Icon(Icons.person_search_rounded, size: 18),
              label: Text(_cliente?.nombre ?? 'Cliente'),
              selected: _cliente != null,
              onSelected: (_) => _elegirCliente(todos),
              onDeleted: _cliente == null ? null : () => setState(() => _cliente = null),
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
    final b = Theme.of(context).brightness;
    final todos = ref.watch(presupuestosProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: BarraBusqueda(
              key: const Key('presupuestos_buscar'),
              pista: 'Buscar por folio o cliente',
              onChanged: (v) => setState(() => _consulta = v),
            ),
          ),
          _chips(todos.value ?? const []),
          Expanded(
            child: todos.when(
              loading: () => const ListaEsqueleto(),
              error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
              data: (todos) {
                if (todos.isEmpty) {
                  return EstadoVacio(
                    icono: Icons.add_rounded,
                    titulo: 'Aún no tienes presupuestos. ¡Crea el primero!',
                    mensaje: 'Cada cotización será una casa de tu calle. Cuando la aprueben, se le prende la luz.',
                    accion: PrimaryButton(
                      expandido: false,
                      onPressed: () => context.push(Rutas.presupuestoNuevo),
                      icono: Icons.add_rounded,
                      texto: 'Nueva cotización',
                    ),
                  );
                }
                final lista = filtro.aplicar(todos);
                if (lista.isEmpty) {
                  return const EstadoVacio(
                    icono: Icons.filter_alt_off_rounded,
                    titulo: 'Ninguna cotización con estos filtros',
                    mensaje: 'Quita algún filtro para ver más resultados.',
                  );
                }
                // La calle: casas pegadas, de lado a lado de la pantalla.
                return ListView.builder(
                  padding: EdgeInsets.only(top: 2, bottom: Espacios.finalDeLista(context, extra: 24)),
                  itemCount: lista.length,
                  itemBuilder: (context, i) => _Casa(
                    lista[i],
                    detras: i == 0 ? null : CasaCotizacion.pintura(lista[i - 1]).zoclo(b),
                    ultima: i == lista.length - 1,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Píldora de filtro con su número (Todas 12, Enviada 4…) y la luz del
/// estado.
class _Pildora extends StatelessWidget {
  const _Pildora({required this.texto, required this.cuenta, required this.activa, required this.alTocar, this.luz});

  final String texto;
  final int cuenta;
  final bool activa;
  final VoidCallback alTocar;
  final LuzVentana? luz;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = FachadaTheme.of(context);
    final color = activa ? k.sobreTinta : c.onSurface;
    return Semantics(
      selected: activa,
      button: true,
      label: '$texto, $cuenta',
      excludeSemantics: true,
      child: Material(
        color: activa ? k.tinta : c.surfaceContainerHigh,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('filtro_$texto'),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                if (luz != null) ...[PuntoLuz(estado: luz!, marco: color, tam: 14), const SizedBox(width: 8)],
                Text('$texto $cuenta', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una casa de la lista: al abrirla, sus ventanas crecen hasta el detalle.
class _Casa extends ConsumerWidget {
  const _Casa(this.p, {required this.detras, required this.ultima});
  final Presupuesto p;
  final Color? detras;
  final bool ultima;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El pago se refleja aquí en cuanto el cliente avisa o se confirma.
    final pago = SituacionPago.de(ref.watch(pagoEnListaProvider(p.id)));
    return CasaEnCalle(
      p,
      volar: true,
      detras: detras,
      ultima: ultima,
      nota: pago == null ? null : EtiquetaPago(pago),
      onTap: () => context.push(Rutas.presupuesto(p.id)),
    );
  }
}

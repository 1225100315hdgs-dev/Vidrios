import 'dart:ui' show FontFeature;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/moderno.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../clientes/presentation/clientes_pantalla.dart';
import '../data/presupuestos_repositorio.dart';
import '../domain/presupuesto.dart';
import 'estado_chip.dart';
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
                dividerHeight: 0,
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: Theme.of(context).colorScheme.onPrimary,
                unselectedLabelColor: Theme.of(context).colorScheme.onSurfaceVariant,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                indicator: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.tertiary],
                  ),
                ),
                tabs: const [
                  Tab(height: 40, text: 'Cotizaciones'),
                  Tab(height: 40, text: 'Clientes'),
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
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text('Filtrar por cliente', style: Theme.of(ctx).textTheme.titleLarge),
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
    final ahora = DateTime.now();
    final cuentas = <EstadoPresupuesto, int>{};
    for (final p in todos) {
      final e = p.estadoEfectivo(ahora);
      cuentas[e] = (cuentas[e] ?? 0) + 1;
    }
    Widget separado(Widget w) => Padding(padding: const EdgeInsets.only(right: 8), child: w);
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
        children: [
          separado(
            FilterChip(
              avatar: const Icon(Icons.date_range_rounded, size: 18),
              label: Text(_rango == null ? 'Fecha' : '${Fechas.corta(_rango!.start)} – ${Fechas.corta(_rango!.end)}'),
              selected: _rango != null,
              showCheckmark: false,
              onSelected: (_) => _elegirRango(),
              onDeleted: _rango == null ? null : () => setState(() => _rango = null),
            ),
          ),
          separado(
            FilterChip(
              avatar: const Icon(Icons.person_search_rounded, size: 18),
              label: Text(_cliente?.nombre ?? 'Cliente'),
              selected: _cliente != null,
              showCheckmark: false,
              onSelected: (_) => _elegirCliente(todos),
              onDeleted: _cliente == null ? null : () => setState(() => _cliente = null),
            ),
          ),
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
                  colores: coloresEstado(e),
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
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final todos = ref.watch(presupuestosProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
                    icono: Icons.request_quote_rounded,
                    titulo: 'Aún no tienes presupuestos. ¡Crea el primero!',
                    mensaje: 'En un par de minutos tendrás tu primera cotización en PDF.',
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
                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, Espacios.finalDeLista(context, extra: 96)),
                  itemCount: lista.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final p = lista[i];
                    return EntradaEscalonada(indice: i, child: _TarjetaCotizacion(p));
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Píldora de filtro con su número (Todas 12, Enviada 4…).
class _Pildora extends StatelessWidget {
  const _Pildora({
    required this.texto,
    required this.cuenta,
    required this.activa,
    required this.alTocar,
    this.colores,
  });

  final String texto;
  final int cuenta;
  final bool activa;
  final VoidCallback alTocar;
  final List<Color>? colores;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final color = colores?.first ?? c.primary;
    return Semantics(
      selected: activa,
      button: true,
      label: '$texto, $cuenta',
      excludeSemantics: true,
      child: InkWell(
        key: Key('filtro_$texto'),
        borderRadius: BorderRadius.circular(20),
        onTap: alTocar,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: activa ? c.primary : color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: activa ? c.primary : color.withValues(alpha: 0.35)),
          ),
          child: Text(
            '$texto $cuenta',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: activa ? c.onPrimary : c.onSurface,
              fontWeight: activa ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de cotización: iniciales del color del estado, cliente, total,
/// folio y una barrita que dice qué tan avanzada va.
class _TarjetaCotizacion extends ConsumerWidget {
  const _TarjetaCotizacion(this.p);
  final Presupuesto p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El pago se refleja aquí en cuanto el cliente avisa o se confirma.
    final pago = SituacionPago.de(ref.watch(pagoEnListaProvider(p.id)));
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final estado = p.estadoEfectivo();
    final colores = coloresEstado(estado);
    final tono = EstadoChip.tono(estado, CristalTheme.of(context));
    return GlassCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push(Rutas.presupuesto(p.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HeroSuave(
                etiqueta: 'cotizacion_${p.id}',
                child: AvatarIniciales(p.clienteNombre, tamano: 44, colores: colores),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.clienteNombre.trim().isEmpty ? 'Sin nombre' : p.clienteNombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${p.folio} · ${Fechas.corta(p.fecha)} · ${p.tipoTrabajo.etiqueta}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Dinero.formatear(p.totalCentavos),
                style: t.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: avanceEstado(estado),
                    minHeight: 6,
                    color: tono.contenido,
                    backgroundColor: c.surfaceContainerHighest,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              EstadoChip(estado),
            ],
          ),
          if (pago != null) ...[
            const SizedBox(height: 8),
            EtiquetaPago(pago),
          ],
        ],
      ),
    );
  }
}

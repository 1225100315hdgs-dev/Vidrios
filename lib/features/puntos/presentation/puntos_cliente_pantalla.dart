import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/prisma.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../clientes/domain/cliente.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../data/puntos_repositorio.dart';
import '../domain/puntos.dart';

/// Resumen de puntos para la ficha del cliente.
class PuntosResumenCliente extends ConsumerWidget {
  const PuntosResumenCliente({super.key, required this.cliente});
  final Cliente cliente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movs = (ref.watch(movimientosPuntosProvider).value ?? const <MovimientoPuntos>[])
        .where((m) => m.clienteId == cliente.id);
    final saldo = ProgramaPuntos.saldo(movs);
    final pendientes = ProgramaPuntos.comprasPendientes(
        cliente.id, ref.watch(presupuestosProvider).value ?? const [], movs);
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return GlassCard(
      key: const Key('cliente_puntos'),
      degradado: k.encabezado,
      onTap: () => context.push(Rutas.puntosCliente(cliente.id)),
      child: Row(children: [
        Icon(Icons.stars_rounded, color: sobre, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$saldo puntos', style: t.titleLarge?.copyWith(color: sobre)),
            Text(
              pendientes.isEmpty
                  ? 'Equivalen a ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de descuento'
                  : '${pendientes.length} compra(s) por acreditar',
              style: t.bodyMedium?.copyWith(color: sobre),
            ),
          ]),
        ),
        Icon(Icons.chevron_right_rounded, color: sobre),
      ]),
    );
  }
}

/// Puntos de un cliente: saldo, compras por acreditar, recomendaciones,
/// canje (administrador) e historial.
class PuntosClientePantalla extends ConsumerStatefulWidget {
  const PuntosClientePantalla({super.key, required this.clienteId});
  final String clienteId;

  @override
  ConsumerState<PuntosClientePantalla> createState() => _PuntosClienteState();
}

class _PuntosClienteState extends ConsumerState<PuntosClientePantalla> {
  bool _ocupado = false;

  Future<void> _hacer(Future<void> Function() accion, String exito) async {
    setState(() => _ocupado = true);
    try {
      await accion();
      if (mounted) Avisos.snack(context, exito);
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<String?> _pedirTexto(String titulo, String etiqueta) async {
    final ctrl = TextEditingController();
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: etiqueta),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Aceptar')),
        ],
      ),
    );
    // Sin dispose aquí: el cuadro aún usa el controlador mientras se cierra
    // (animación de salida); el recolector lo libera después.
    return r;
  }

  Future<(int, String)?> _pedirPuntos(String titulo, {required bool permitirNegativo, int? sugerido}) async {
    final puntos = TextEditingController(text: sugerido?.toString() ?? '');
    final nota = TextEditingController();
    final r = await showDialog<(int, String)>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: puntos,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(signed: permitirNegativo),
            decoration: InputDecoration(
              labelText: 'Puntos',
              helperText: permitirNegativo ? 'Usa - para restar' : null,
            ),
          ),
          TextField(
            controller: nota,
            decoration: const InputDecoration(labelText: 'Nota (opcional)'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(puntos.text.trim());
              if (n == null) return;
              Navigator.pop(ctx, (n, nota.text));
            },
            child: const Text('Aceptar'),
          ),
        ],
      ),
    );
    // Sin dispose: el cuadro aún los usa mientras se cierra.
    return r;
  }

  @override
  Widget build(BuildContext context) {
    final clientes = ref.watch(clientesProvider).value ?? const <Cliente>[];
    final cliente = clientes.where((c) => c.id == widget.clienteId).firstOrNull;
    final todos = ref.watch(movimientosPuntosProvider).value ?? const <MovimientoPuntos>[];
    final movs = todos.where((m) => m.clienteId == widget.clienteId).toList();
    final saldo = ProgramaPuntos.saldo(movs);
    final pendientes = ProgramaPuntos.comprasPendientes(
        widget.clienteId, ref.watch(presupuestosProvider).value ?? const [], movs);
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final repo = ref.read(puntosRepositorioProvider);
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;

    if (cliente == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Puntos')),
        body: const ListaEsqueleto(),
      );
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: Text('Puntos de ${cliente.nombre.split(' ').first}')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: [
                GlassCard(
                  degradado: k.encabezado,
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(cliente.nombre, style: t.titleMedium?.copyWith(color: sobre)),
                    const SizedBox(height: 6),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: saldo.toDouble()),
                      duration: const Duration(milliseconds: 700),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => Text('${v.round()} puntos',
                          key: const Key('puntos_saldo'),
                          style: t.displaySmall?.copyWith(color: sobre, fontWeight: FontWeight.w700)),
                    ),
                    Text('= ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de descuento',
                        style: t.bodyLarge?.copyWith(color: sobre)),
                    const SizedBox(height: 10),
                    const LineaPrisma(ancho: 32),
                  ]),
                ),
                const SizedBox(height: 12),
                if (pendientes.isNotEmpty)
                  GlassCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text('Compras por acreditar', style: t.titleMedium),
                      for (final p in pendientes)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text('${p.folio} · ${Dinero.formatear(p.totalCentavos)}'),
                          subtitle: Text(Fechas.corta(p.fecha)),
                          trailing: FilledButton(
                            onPressed: _ocupado
                                ? null
                                : () => _hacer(() => repo.acreditarCompra(p),
                                    '+${ProgramaPuntos.puntosPorCompra(p.totalCentavos)} puntos'),
                            child: Text('+${ProgramaPuntos.puntosPorCompra(p.totalCentavos)}'),
                          ),
                        ),
                    ]),
                  ),
                if (pendientes.isNotEmpty) const SizedBox(height: 12),
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Acciones', style: t.titleMedium),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const Key('puntos_recomendacion'),
                      onPressed: _ocupado
                          ? null
                          : () async {
                              final quien = await _pedirTexto(
                                  'Recomendación (+${ProgramaPuntos.puntosRecomendacion})',
                                  '¿A quién recomendó?');
                              if (quien == null) return;
                              await _hacer(() => repo.recomendacion(cliente, quien),
                                  '+${ProgramaPuntos.puntosRecomendacion} puntos por recomendar');
                            },
                      icon: const Icon(Icons.group_add_rounded),
                      label: Text('Recomendó a alguien (+${ProgramaPuntos.puntosRecomendacion})'),
                    ),
                    if (esAdmin) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        key: const Key('puntos_canjear'),
                        onPressed: _ocupado || saldo < ProgramaPuntos.minimoCanje
                            ? null
                            : () async {
                                final r = await _pedirPuntos('Canjear puntos',
                                    permitirNegativo: false, sugerido: saldo);
                                if (r == null) return;
                                await _hacer(
                                  () => repo.canjear(cliente, r.$1, saldo, r.$2),
                                  'Canje registrado: aplica '
                                      '${Dinero.formatear(ProgramaPuntos.valorCentavos(r.$1))} '
                                      'de descuento en su cotización.',
                                );
                              },
                        icon: const Icon(Icons.redeem_rounded),
                        label: Text(saldo < ProgramaPuntos.minimoCanje
                            ? 'Canje desde ${ProgramaPuntos.minimoCanje} puntos'
                            : 'Canjear por descuento'),
                      ),
                      TextButton.icon(
                        onPressed: _ocupado
                            ? null
                            : () async {
                                final r = await _pedirPuntos('Ajustar puntos', permitirNegativo: true);
                                if (r == null) return;
                                await _hacer(() => repo.ajustar(cliente, r.$1, r.$2), 'Ajuste registrado');
                              },
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Ajuste manual'),
                      ),
                    ],
                    TextButton.icon(
                      onPressed: cliente.telefono.length == 10
                          ? () => Contacto.whatsApp(cliente.telefono,
                              mensaje: 'Hola ${cliente.nombre.split(' ').first}, tienes $saldo '
                                  'puntos en ${negocio.isEmpty ? 'la vidriería' : negocio}: '
                                  '${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de '
                                  'descuento para tu próximo trabajo. Por cada persona que nos '
                                  'recomiendes ganas ${ProgramaPuntos.puntosRecomendacion} puntos más.')
                          : null,
                      icon: const Icon(Icons.chat_rounded),
                      label: const Text('Avisarle su saldo por WhatsApp'),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                GlassCard(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text('Historial', style: t.titleMedium),
                    if (movs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text('Sin movimientos todavía.'),
                      ),
                    for (final m in movs)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(switch (m.tipo) {
                          TipoMovimiento.compra => Icons.shopping_bag_rounded,
                          TipoMovimiento.recomendacion => Icons.group_add_rounded,
                          TipoMovimiento.canje => Icons.redeem_rounded,
                          TipoMovimiento.ajuste => Icons.tune_rounded,
                        }),
                        title: Text(m.descripcion.isEmpty ? m.tipo.etiqueta : m.descripcion),
                        subtitle: Text(Fechas.corta(m.fecha)),
                        trailing: Text(
                          '${m.puntos > 0 ? '+' : ''}${m.puntos}',
                          style: t.titleSmall?.copyWith(
                              color: m.puntos > 0 ? k.exito.contenido : k.peligro.contenido),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 12),
                Text(
                  'Reglas: 1 punto por cada \$20 de compra, ${ProgramaPuntos.puntosRecomendacion} '
                  'por recomendación. 1 punto = \$1 de descuento, desde '
                  '${ProgramaPuntos.minimoCanje} puntos. El descuento se aplica en la '
                  'cotización (campo Descuento).',
                  style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

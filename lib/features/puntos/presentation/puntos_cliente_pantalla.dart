import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/fachada.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/widgets/primary_button.dart';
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
    final movs = (ref.watch(movimientosPuntosProvider).value ?? const <MovimientoPuntos>[]).where(
      (m) => m.clienteId == cliente.id,
    );
    final saldo = ProgramaPuntos.saldo(movs);
    final pendientes = ProgramaPuntos.comprasPendientes(
      cliente.id,
      ref.watch(presupuestosProvider).value ?? const [],
      movs,
    );
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final pintura = Pintura.para(cliente.id);
    final tinta = pintura.tinta(b);
    return Bloque(
      key: const Key('cliente_puntos'),
      pintura: pintura,
      padding: const EdgeInsets.fromLTRB(20, 16, 14, 18),
      onTap: () => context.push(Rutas.puntosCliente(cliente.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$saldo puntos', style: t.headlineMedium?.copyWith(color: tinta)),
                const SizedBox(height: 6),
                Text(
                  pendientes.isEmpty
                      ? 'Equivalen a ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de descuento'
                      : '${pendientes.length} compra(s) por acreditar',
                  style: t.bodyMedium?.copyWith(color: tinta),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: tinta),
        ],
      ),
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
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
          ],
        ),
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
      widget.clienteId,
      ref.watch(presupuestosProvider).value ?? const [],
      movs,
    );
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final repo = ref.read(puntosRepositorioProvider);
    final negocio = ref.watch(configuracionActualProvider).nombre;
    final k = FachadaTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    if (cliente == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Puntos')),
        body: const ListaEsqueleto(),
      );
    }

    final b = Theme.of(context).brightness;
    final pintura = Pintura.para(cliente.id);
    final alCanje = (saldo / ProgramaPuntos.minimoCanje).clamp(0.0, 1.0);

    return Scaffold(
      appBar: BarraMuro(pintura: pintura),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.only(bottom: 24)),
              children: [
                // Saldo en letra de barda; abajo, cuánto falta para canjear.
                ColoredBox(
                  color: pintura.muro(b),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Puntos de ${cliente.nombre}', style: t.titleMedium?.copyWith(color: pintura.tinta(b))),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(end: saldo.toDouble()),
                          duration: const Duration(milliseconds: 700),
                          curve: Curves.easeOutCubic,
                          builder: (_, v, _) => FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${v.round()} puntos',
                              key: const Key('puntos_saldo'),
                              style: AppTheme.rotulo(64).copyWith(color: pintura.tinta(b)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Valen ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de descuento',
                          style: t.titleSmall?.copyWith(color: pintura.tinta(b)),
                        ),
                      ],
                    ),
                  ),
                ),
                ColoredBox(
                  color: pintura.zoclo(b),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                    child: SobreMuro(
                      fondo: pintura.zoclo(b),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HileraVentanas(valor: alCanje, alto: 22, ventanas: 10),
                          const SizedBox(height: 8),
                          Text(
                            saldo >= ProgramaPuntos.minimoCanje
                                ? 'Ya puede canjear'
                                : 'Le faltan ${ProgramaPuntos.minimoCanje - saldo} para canjear',
                            style: t.labelLarge?.copyWith(color: pintura.tintaZoclo(b)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pendientes.isNotEmpty) ...[
                        Seccion(
                          titulo: 'Compras por acreditar',
                          child: Column(
                            children: [
                              for (final p in pendientes)
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text('${p.folio}, ${Dinero.formatear(p.totalCentavos)}'),
                                  subtitle: Text(Fechas.corta(p.fecha)),
                                  trailing: FilledButton(
                                    onPressed: _ocupado
                                        ? null
                                        : () => _hacer(
                                            () => repo.acreditarCompra(p),
                                            '+${ProgramaPuntos.puntosPorCompra(p.totalCentavos)} puntos',
                                          ),
                                    child: Text('+${ProgramaPuntos.puntosPorCompra(p.totalCentavos)}'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                      if (esAdmin) ...[
                        PrimaryButton(
                          key: const Key('puntos_canjear'),
                          icono: Icons.redeem_rounded,
                          texto: saldo < ProgramaPuntos.minimoCanje
                              ? 'Canje desde ${ProgramaPuntos.minimoCanje} puntos'
                              : 'Canjear por descuento',
                          onPressed: _ocupado || saldo < ProgramaPuntos.minimoCanje
                              ? null
                              : () async {
                                  final r = await _pedirPuntos(
                                    'Canjear puntos',
                                    permitirNegativo: false,
                                    sugerido: saldo,
                                  );
                                  if (r == null) return;
                                  await _hacer(
                                    () => repo.canjear(cliente, r.$1, saldo, r.$2),
                                    'Canje registrado: aplica '
                                    '${Dinero.formatear(ProgramaPuntos.valorCentavos(r.$1))} '
                                    'de descuento en su cotización.',
                                  );
                                },
                        ),
                        const SizedBox(height: 12),
                      ],
                      _Accion(
                        clave: const Key('puntos_recomendacion'),
                        icono: Icons.group_add_rounded,
                        texto: 'Recomendó a alguien',
                        detalle: 'Gana ${ProgramaPuntos.puntosRecomendacion} puntos',
                        onTap: _ocupado
                            ? null
                            : () async {
                                final quien = await _pedirTexto(
                                  'Recomendación (+${ProgramaPuntos.puntosRecomendacion})',
                                  '¿A quién recomendó?',
                                );
                                if (quien == null) return;
                                await _hacer(
                                  () => repo.recomendacion(cliente, quien),
                                  '+${ProgramaPuntos.puntosRecomendacion} puntos por recomendar',
                                );
                              },
                      ),
                      _Accion(
                        icono: Icons.chat_rounded,
                        texto: 'Avisarle su saldo por WhatsApp',
                        detalle: cliente.telefono.length == 10 ? null : 'Falta su teléfono de 10 dígitos',
                        onTap: cliente.telefono.length == 10
                            ? () => Contacto.whatsApp(
                                cliente.telefono,
                                mensaje:
                                    'Hola ${cliente.nombre.split(' ').first}, tienes $saldo '
                                    'puntos en ${negocio.isEmpty ? 'la vidriería' : negocio}: '
                                    '${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de '
                                    'descuento para tu próximo trabajo. Por cada persona que nos '
                                    'recomiendes ganas ${ProgramaPuntos.puntosRecomendacion} puntos más.',
                              )
                            : null,
                      ),
                      if (esAdmin)
                        _Accion(
                          icono: Icons.tune_rounded,
                          texto: 'Ajuste manual',
                          detalle: 'Suma o resta puntos',
                          onTap: _ocupado
                              ? null
                              : () async {
                                  final r = await _pedirPuntos('Ajustar puntos', permitirNegativo: true);
                                  if (r == null) return;
                                  await _hacer(() => repo.ajustar(cliente, r.$1, r.$2), 'Ajuste registrado');
                                },
                        ),
                      const SizedBox(height: 30),
                      Seccion(
                        titulo: 'Historial',
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (movs.isEmpty) const Text('Sin movimientos todavía.'),
                            for (final m in movs)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: IconoAzulejo(switch (m.tipo) {
                                  TipoMovimiento.compra => Icons.shopping_bag_rounded,
                                  TipoMovimiento.recomendacion => Icons.group_add_rounded,
                                  TipoMovimiento.canje => Icons.redeem_rounded,
                                  TipoMovimiento.ajuste => Icons.tune_rounded,
                                }, pintura: pintura),
                                title: Text(m.descripcion.isEmpty ? m.tipo.etiqueta : m.descripcion),
                                subtitle: Text(Fechas.corta(m.fecha)),
                                trailing: Text(
                                  '${m.puntos > 0 ? '+' : ''}${m.puntos}',
                                  style: t.headlineSmall?.copyWith(
                                    color: m.puntos > 0 ? k.exito.contenido : k.peligro.contenido,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Reglas: 1 punto por cada \$20 de compra, ${ProgramaPuntos.puntosRecomendacion} '
                        'por recomendación. 1 punto = \$1 de descuento, desde '
                        '${ProgramaPuntos.minimoCanje} puntos. El descuento se aplica en la '
                        'cotización (campo Descuento).',
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ],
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

/// Renglón que hace algo: azulejo, qué hace y su detalle.
class _Accion extends StatelessWidget {
  const _Accion({this.clave, required this.icono, required this.texto, this.detalle, required this.onTap});

  final Key? clave;
  final IconData icono;
  final String texto;
  final String? detalle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    key: clave,
    contentPadding: EdgeInsets.zero,
    enabled: onTap != null,
    onTap: onTap,
    leading: IconoAzulejo(icono),
    title: Text(texto),
    subtitle: detalle == null ? null : Text(detalle!),
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}

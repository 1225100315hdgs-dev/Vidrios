import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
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
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Hoja(
      key: const Key('cliente_puntos'),
      canto: k.vidrio,
      avance: (saldo / ProgramaPuntos.minimoCanje).clamp(0.0, 1.0),
      padding: const EdgeInsets.fromLTRB(18, 15, 14, 19),
      onTap: () => context.push(Rutas.puntosCliente(cliente.id)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$saldo puntos', style: t.titleLarge),
                Text(
                  pendientes.isEmpty
                      ? 'Equivalen a ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de descuento'
                      : '${pendientes.length} compra(s) por acreditar',
                  style: t.bodySmall?.copyWith(color: k.tenue),
                ),
              ],
            ),
          ),
          Icon(Iconos.derecha, size: 18, color: k.tenue),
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
        scrollable: true,
        title: Text(titulo),
        content: TextField(
          controller: ctrl,
          inputFormatters: hasta(150),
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
        scrollable: true,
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
              inputFormatters: hasta(200),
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
    final asincrono = ref.watch(clientesProvider);
    final clientes = asincrono.value ?? const <Cliente>[];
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
    final k = Showroom.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    if (cliente == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Puntos')),
        body: asincrono.isLoading
            ? const ListaEsqueleto()
            : const EstadoVacio(icono: Iconos.sinPersona, titulo: 'Este cliente ya no está en tu lista'),
      );
    }

    final alCanje = (saldo / ProgramaPuntos.minimoCanje).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(title: Text('Puntos de ${cliente.nombre}')),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(AppTheme.margen, 6, AppTheme.margen, 24)),
              children: [
                // Saldo, cuánto vale y cuánto falta para canjear.
                Hoja(
                  canto: k.vidrio,
                  avance: alCanje,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: saldo.toDouble()),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) => FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('${v.round()} puntos', key: const Key('puntos_saldo'), style: t.displaySmall),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Valen ${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de descuento',
                        style: t.bodyMedium?.copyWith(color: k.tenue),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        saldo >= ProgramaPuntos.minimoCanje
                            ? 'Ya puede canjear'
                            : 'Le faltan ${ProgramaPuntos.minimoCanje - saldo} para canjear',
                        style: t.titleSmall,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (pendientes.isNotEmpty) ...[
                        Seccion(
                          titulo: 'Compras por acreditar',
                          child: HojaFilas(
                            sangria: 16,
                            hijos: [
                              for (final p in pendientes)
                                ListTile(
                                  title: Text('${p.folio}, ${Dinero.formatear(p.totalCentavos)}'),
                                  subtitle: Text(Fechas.corta(p.fecha)),
                                  trailing: OutlinedButton(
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
                        const SizedBox(height: 26),
                      ],
                      if (esAdmin) ...[
                        PrimaryButton(
                          key: const Key('puntos_canjear'),
                          icono: Iconos.regalo,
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
                      HojaFilas(
                        hijos: [
                          _Accion(
                            clave: const Key('puntos_recomendacion'),
                            icono: Iconos.agregarPersona,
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
                            icono: Iconos.mensaje,
                            texto: 'Avisarle su saldo por WhatsApp',
                            detalle: cliente.telefono.length == 10 ? null : 'Falta su teléfono de 10 dígitos',
                            onTap: cliente.telefono.length == 10
                                ? () => Avisos.abrir(
                                    context,
                                    Contacto.whatsApp(
                                      cliente.telefono,
                                      mensaje:
                                          'Hola ${cliente.nombre.split(' ').first}, tienes $saldo '
                                          'puntos en ${negocio.isEmpty ? 'la vidriería' : negocio}: '
                                          '${Dinero.formatear(ProgramaPuntos.valorCentavos(saldo))} de '
                                          'descuento para tu próximo trabajo. Por cada persona que nos '
                                          'recomiendes ganas ${ProgramaPuntos.puntosRecomendacion} puntos más.',
                                    ),
                                  )
                                : null,
                          ),
                          if (esAdmin)
                            _Accion(
                              icono: Iconos.ajustar,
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
                        ],
                      ),
                      const SizedBox(height: 26),
                      Seccion(
                        titulo: 'Historial',
                        child: HojaFilas(
                          hijos: [
                            if (movs.isEmpty) const ListTile(title: Text('Sin movimientos todavía.')),
                            for (final m in movs)
                              ListTile(
                                leading: Icon(switch (m.tipo) {
                                  TipoMovimiento.compra => Iconos.bolsa,
                                  TipoMovimiento.recomendacion => Iconos.agregarPersona,
                                  TipoMovimiento.canje => Iconos.regalo,
                                  TipoMovimiento.ajuste => Iconos.ajustar,
                                }),
                                title: Text(m.descripcion.isEmpty ? m.tipo.etiqueta : m.descripcion),
                                subtitle: Text(Fechas.corta(m.fecha)),
                                trailing: Text(
                                  '${m.puntos > 0 ? '+' : ''}${m.puntos}',
                                  style: t.titleMedium?.copyWith(
                                    color: m.puntos > 0 ? k.exito.contenido : k.peligro.contenido,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          'Reglas: 1 punto por cada \$20 de compra, ${ProgramaPuntos.puntosRecomendacion} '
                          'por recomendación. 1 punto = \$1 de descuento, desde '
                          '${ProgramaPuntos.minimoCanje} puntos. El descuento se aplica en la '
                          'cotización (campo Descuento).',
                          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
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
    );
  }
}

/// Renglón que hace algo: ícono, qué hace y su detalle.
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
    enabled: onTap != null,
    onTap: onTap,
    leading: Icon(icono),
    title: Text(texto),
    subtitle: detalle == null ? null : Text(detalle!),
    trailing: Icon(Iconos.derecha, size: 18, color: Showroom.of(context).tenue),
  );
}

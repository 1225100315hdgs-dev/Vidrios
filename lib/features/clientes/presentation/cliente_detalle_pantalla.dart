import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../puntos/presentation/puntos_cliente_pantalla.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/estado_chip.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../usuarios/data/usuarios_repositorio.dart';
import '../../usuarios/presentation/usuarios_pantalla.dart';
import '../data/clientes_repositorio.dart';
import '../domain/cliente.dart';

final _clienteProvider = StreamProvider.autoDispose.family<Cliente?, String>(
    (ref, id) => ref.watch(clientesRepositorioProvider).observar(id));

final _historialProvider =
    StreamProvider.autoDispose.family<List<Presupuesto>, String>(
        (ref, id) => ref.watch(presupuestosRepositorioProvider).delCliente(id));

class ClienteDetallePantalla extends ConsumerWidget {
  const ClienteDetallePantalla({super.key, required this.clienteId});

  final String clienteId;

  Future<void> _eliminar(BuildContext context, WidgetRef ref, Cliente c) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Eliminar cliente',
      mensaje: 'Si ${c.nombre} tiene presupuestos, se archivará para no '
          'perder el historial. Si no tiene, se borrará definitivamente.',
      aceptar: 'Eliminar',
      destructivo: true,
    );
    if (!ok || !context.mounted) return;
    try {
      final r = await ref.read(clientesRepositorioProvider).eliminar(c);
      if (!context.mounted) return;
      Avisos.snack(
          context,
          r == ResultadoBaja.archivado
              ? 'Tenía presupuestos: se archivó.'
              : 'Cliente eliminado');
      context.pop();
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Future<void> _abrir(BuildContext context, Future<bool> accion) async {
    if (!await accion && context.mounted) {
      Avisos.snack(context, 'No hay una app instalada para abrir esto.',
          error: true);
    }
  }

  /// Crea un código para que el cliente entre a la app y vea SUS cotizaciones.
  Future<void> _invitarApp(BuildContext context, WidgetRef ref, Cliente c) async {
    try {
      final inv = await ref.read(usuariosRepositorioProvider).invitar(
            rol: Rol.cliente,
            negocioNombre: ref.read(configuracionActualProvider).nombre,
            clienteId: c.id,
            clienteNombre: c.nombre,
          );
      if (context.mounted) await mostrarInvitacion(context, inv);
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esAdmin = ref.watch(sesionActualProvider).esAdmin;
    final cliente = ref.watch(_clienteProvider(clienteId));
    return cliente.when(
      loading: () => Scaffold(appBar: AppBar(), body: const ListaEsqueleto(filas: 3)),
      error: (e, _) => Scaffold(
          appBar: AppBar(),
          body: EstadoVacio(
              icono: Icons.error_outline, titulo: Fallo.mensajeDe(e))),
      data: (c) {
        if (c == null) {
          return Scaffold(
              appBar: AppBar(),
              body: const EstadoVacio(
                  icono: Icons.person_off_outlined,
                  titulo: 'Este cliente ya no existe'));
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Cliente'),
            actions: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(Rutas.clienteEditar(c.id)),
              ),
              if (esAdmin && !c.archivado)
                IconButton(
                  tooltip: 'Eliminar',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _eliminar(context, ref, c),
                ),
              if (esAdmin && c.archivado)
                IconButton(
                  tooltip: 'Desarchivar',
                  icon: const Icon(Icons.unarchive_outlined),
                  onPressed: () =>
                      ref.read(clientesRepositorioProvider).desarchivar(c),
                ),
            ],
          ),
          body: ListView(
            padding: Espacios.lista(context, const EdgeInsets.all(16)),
            children: [
              Row(children: [
                CircleAvatar(radius: 28, child: Text(c.iniciales)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.nombre,
                          style: Theme.of(context).textTheme.titleLarge),
                      Text(c.archivado
                          ? 'Archivado · cliente desde ${Fechas.corta(c.creadoEn)}'
                          : 'Cliente desde ${Fechas.corta(c.creadoEn)}'),
                    ],
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _abrir(context, Contacto.llamar(c.telefono)),
                    icon: const Icon(Icons.call_outlined),
                    label: const Text('Llamar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _abrir(context, Contacto.whatsApp(c.telefono)),
                    icon: const Icon(Icons.chat_outlined),
                    label: const Text('WhatsApp'),
                  ),
                ),
                if (c.direccion != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _abrir(context, Contacto.mapa(c.direccion!)),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Mapa'),
                    ),
                  ),
                ],
              ]),
              const SizedBox(height: 8),
              if (!c.archivado)
                FilledButton.icon(
                  key: const Key('cliente_nueva_cotizacion'),
                  onPressed: () => context.push(Rutas.presupuestoParaCliente(c.id)),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Nueva cotización para este cliente'),
                ),
              const SizedBox(height: 4),
              Wrap(spacing: 4, children: [
                TextButton.icon(
                  key: const Key('cliente_mensaje_rapido'),
                  onPressed: () => context.push(Rutas.mensajesPara(c.id)),
                  icon: const Icon(Icons.quickreply_rounded),
                  label: const Text('Mensaje rápido'),
                ),
                TextButton.icon(
                  key: const Key('cliente_agendar'),
                  onPressed: () => context.push(Rutas.visitaNueva(clienteId: c.id)),
                  icon: const Icon(Icons.event_available_rounded),
                  label: const Text('Agendar visita'),
                ),
                if (esAdmin && !c.archivado)
                  TextButton.icon(
                    key: const Key('cliente_invitar_app'),
                    onPressed: () => _invitarApp(context, ref, c),
                    icon: const Icon(Icons.phone_iphone_rounded),
                    label: const Text('Invitar a la app'),
                  ),
              ]),
              const SizedBox(height: 8),
              PuntosResumenCliente(cliente: c),
              const SizedBox(height: 8),
              Seccion(
                titulo: 'Datos',
                child: Column(children: [
                  _Dato(Icons.phone_outlined, c.telefonoFormateado),
                  if (c.correo != null) _Dato(Icons.email_outlined, c.correo!),
                  if (c.direccion != null) _Dato(Icons.place_outlined, c.direccion!),
                  if (c.rfc != null) _Dato(Icons.badge_outlined, 'RFC ${c.rfc}'),
                  if (c.notas.isNotEmpty) _Dato(Icons.notes_outlined, c.notas),
                ]),
              ),
              const SizedBox(height: 12),
              _Historial(clienteId: c.id),
            ],
          ),
        );
      },
    );
  }
}

class _Historial extends ConsumerWidget {
  const _Historial({required this.clienteId});
  final String clienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(_historialProvider(clienteId));
    return Seccion(
      titulo: 'Presupuestos y ventas',
      child: h.when(
        loading: () => const LinearProgressIndicator(),
        error: (e, _) => Text(Fallo.mensajeDe(e)),
        data: (lista) {
          if (lista.isEmpty) {
            return const Text('Todavía no tiene presupuestos.');
          }
          final aceptados =
              lista.where((p) => p.estado == EstadoPresupuesto.aceptado);
          final vendido = aceptados.fold<int>(0, (s, p) => s + p.totalCentavos);
          return Column(children: [
            FilaImporte('Presupuestos', '${lista.length}'),
            FilaImporte('Aceptados', '${aceptados.length} · ${Dinero.formatear(vendido)}'),
            const Divider(),
            for (final p in lista)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(p.folio),
                subtitle: Text(
                    '${Fechas.corta(p.fecha)} · ${p.tipoTrabajo.etiqueta}\n${Dinero.formatear(p.totalCentavos)}'),
                isThreeLine: true,
                trailing: EstadoChip(p.estadoEfectivo()),
                onTap: () => context.push(Rutas.presupuesto(p.id)),
              ),
          ]);
        },
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.texto);
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(icono, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          Expanded(child: Text(texto)),
        ]),
      );
}

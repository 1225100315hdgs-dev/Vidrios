import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../puntos/presentation/puntos_cliente_pantalla.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/contacto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/diseno.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../../usuarios/data/usuarios_repositorio.dart';
import '../../usuarios/presentation/usuarios_pantalla.dart';
import '../data/clientes_repositorio.dart';
import '../domain/cliente.dart';

final _clienteProvider = StreamProvider.autoDispose.family<Cliente?, String>(
  (ref, id) => ref.watch(clientesRepositorioProvider).observar(id),
);

final _historialProvider = StreamProvider.autoDispose.family<List<Presupuesto>, String>(
  (ref, id) => ref.watch(presupuestosRepositorioProvider).delCliente(id),
);

class ClienteDetallePantalla extends ConsumerWidget {
  const ClienteDetallePantalla({super.key, required this.clienteId});

  final String clienteId;

  Future<void> _eliminar(BuildContext context, WidgetRef ref, Cliente c) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Eliminar cliente',
      mensaje:
          'Si ${c.nombre} tiene presupuestos, se archivará para no '
          'perder el historial. Si no tiene, se borrará definitivamente.',
      aceptar: 'Eliminar',
      destructivo: true,
    );
    if (!ok || !context.mounted) return;
    try {
      final r = await ref.read(clientesRepositorioProvider).eliminar(c);
      if (!context.mounted) return;
      Avisos.snack(context, r == ResultadoBaja.archivado ? 'Tenía presupuestos: se archivó.' : 'Cliente eliminado');
      context.pop();
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Future<void> _abrir(BuildContext context, Future<bool> accion) async {
    if (!await accion && context.mounted) {
      Avisos.snack(context, 'No hay una app instalada para abrir esto.', error: true);
    }
  }

  /// Crea un código para que el cliente entre a la app y vea SUS cotizaciones.
  Future<void> _invitarApp(BuildContext context, WidgetRef ref, Cliente c) async {
    try {
      final inv = await ref
          .read(usuariosRepositorioProvider)
          .invitar(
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
        body: EstadoVacio(icono: Iconos.alerta, titulo: Fallo.mensajeDe(e)),
      ),
      data: (c) {
        if (c == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EstadoVacio(icono: Iconos.sinPersona, titulo: 'Este cliente ya no existe'),
          );
        }
        final lista = ref.watch(_historialProvider(c.id)).value ?? const <Presupuesto>[];
        final aceptados = lista.where((p) => p.estado == EstadoPresupuesto.aceptado);
        final vendido = aceptados.fold<int>(0, (s, p) => s + p.totalCentavos);
        final t = Theme.of(context).textTheme;
        final k = Showroom.of(context);
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Iconos.editar),
                onPressed: () => context.push(Rutas.clienteEditar(c.id)),
              ),
              if (esAdmin && !c.archivado)
                IconButton(
                  tooltip: 'Eliminar',
                  icon: const Icon(Iconos.borrar),
                  onPressed: () => _eliminar(context, ref, c),
                ),
              if (esAdmin && c.archivado)
                IconButton(
                  tooltip: 'Desarchivar',
                  icon: const Icon(Iconos.desarchivar),
                  onPressed: () => ref.read(clientesRepositorioProvider).desarchivar(c),
                ),
              const SizedBox(width: 8),
            ],
          ),
          body: ListView(
            padding: Espacios.lista(context, const EdgeInsets.fromLTRB(AppTheme.margen, 6, AppTheme.margen, 24)),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    HeroSuave(etiqueta: 'cliente_${c.id}', child: AvatarIniciales(c.nombre, tamano: 62)),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.nombre, style: t.headlineMedium),
                          const SizedBox(height: 2),
                          Text(
                            c.archivado
                                ? 'Archivado, cliente desde ${Fechas.corta(c.creadoEn)}'
                                : 'Cliente desde ${Fechas.corta(c.creadoEn)}',
                            style: t.bodySmall?.copyWith(color: k.tenue),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              HojaDatos([
                Dato('${lista.length}', 'Cotizadas'),
                Dato('${aceptados.length}', 'Aceptadas'),
                Dato(Dinero.formatear(vendido), 'Vendido'),
              ]),
              const SizedBox(height: AppTheme.hueco),
              PanelAcciones(
                columnas: MediaQuery.sizeOf(context).width > 700 ? 6 : 3,
                hijos: [
                  Accion(
                    icono: Iconos.telefono,
                    texto: 'Llamar',
                    onTap: () => _abrir(context, Contacto.llamar(c.telefono)),
                  ),
                  Accion(
                    icono: Iconos.mensaje,
                    texto: 'WhatsApp',
                    onTap: () => _abrir(context, Contacto.whatsApp(c.telefono)),
                  ),
                  Accion(
                    key: const Key('cliente_mensaje_rapido'),
                    icono: Iconos.mensajesRapidos,
                    texto: 'Mensaje rápido',
                    onTap: () => context.push(Rutas.mensajesPara(c.id)),
                  ),
                  Accion(
                    key: const Key('cliente_agendar'),
                    icono: Iconos.visitaLista,
                    texto: 'Agendar visita',
                    onTap: () => context.push(Rutas.visitaNueva(clienteId: c.id)),
                  ),
                  if (c.direccion != null)
                    Accion(
                      icono: Iconos.mapa,
                      texto: 'Cómo llegar',
                      onTap: () => _abrir(context, Contacto.mapa(c.direccion!)),
                    ),
                  if (esAdmin && !c.archivado)
                    Accion(
                      key: const Key('cliente_invitar_app'),
                      icono: Iconos.celular,
                      texto: 'Invitar a la app',
                      onTap: () => _invitarApp(context, ref, c),
                    ),
                ],
              ),
              if (!c.archivado) ...[
                const SizedBox(height: 18),
                PrimaryButton(
                  key: const Key('cliente_nueva_cotizacion'),
                  onPressed: () => context.push(Rutas.presupuestoParaCliente(c.id)),
                  icono: Iconos.mas,
                  texto: 'Cotizarle algo nuevo',
                ),
              ],
              const SizedBox(height: 28),
              Seccion(
                titulo: 'Datos',
                child: HojaFilas(
                  hijos: [
                    _Linea(Iconos.telefono, c.telefonoFormateado),
                    if (c.correo != null) _Linea(Iconos.correo, c.correo!),
                    if (c.direccion != null) _Linea(Iconos.lugar, c.direccion!),
                    if (c.rfc != null) _Linea(Iconos.credencial, 'RFC ${c.rfc}'),
                    if (c.notas.isNotEmpty) _Linea(Iconos.notas, c.notas),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              PuntosResumenCliente(cliente: c),
              const SizedBox(height: 28),
              const TituloSeccion('Sus cotizaciones'),
              const SizedBox(height: 10),
              _Historial(clienteId: c.id),
            ],
          ),
        );
      },
    );
  }
}

/// Todo lo que se le ha cotizado. Como todas son de la misma persona, el
/// título de cada una es su folio.
class _Historial extends ConsumerWidget {
  const _Historial({required this.clienteId});
  final String clienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(_historialProvider(clienteId));
    Widget texto(String s) => Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(s));
    return h.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => texto(Fallo.mensajeDe(e)),
      data: (lista) => lista.isEmpty
          ? texto('Todavía no tiene presupuestos.')
          : Column(
              children: [
                for (final (i, p) in lista.indexed) ...[
                  if (i > 0) const SizedBox(height: AppTheme.hueco),
                  TarjetaCotizacion(p, titulo: p.folio, onTap: () => context.push(Rutas.presupuesto(p.id))),
                ],
              ],
            ),
    );
  }
}

class _Linea extends StatelessWidget {
  const _Linea(this.icono, this.texto);
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    child: Row(
      children: [
        Icon(icono, size: 20, color: Showroom.of(context).tenue),
        const SizedBox(width: 18),
        Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 15.5))),
      ],
    ),
  );
}

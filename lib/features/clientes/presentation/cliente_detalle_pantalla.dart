import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../presupuestos/presentation/casa_cotizacion.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/azulejos.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/portada.dart';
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
        body: EstadoVacio(icono: Icons.error_rounded, titulo: Fallo.mensajeDe(e)),
      ),
      data: (c) {
        if (c == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EstadoVacio(icono: Icons.person_off_rounded, titulo: 'Este cliente ya no existe'),
          );
        }
        final pintura = Pintura.para(c.nombre);
        Widget margen(Widget w, {double arriba = 32}) =>
            Padding(padding: EdgeInsets.fromLTRB(20, arriba, 20, 0), child: w);
        return Scaffold(
          appBar: BarraMuro(
            pintura: pintura,
            acciones: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_rounded),
                onPressed: () => context.push(Rutas.clienteEditar(c.id)),
              ),
              if (esAdmin && !c.archivado)
                IconButton(
                  tooltip: 'Eliminar',
                  icon: const Icon(Icons.delete_rounded),
                  onPressed: () => _eliminar(context, ref, c),
                ),
              if (esAdmin && c.archivado)
                IconButton(
                  tooltip: 'Desarchivar',
                  icon: const Icon(Icons.unarchive_rounded),
                  onPressed: () => ref.read(clientesRepositorioProvider).desarchivar(c),
                ),
            ],
          ),
          body: ListView(
            padding: EdgeInsets.only(bottom: Espacios.finalDeLista(context, extra: 0)),
            children: [
              _ParedCliente(cliente: c, pintura: pintura),
              PanelAzulejos(
                columnas: MediaQuery.sizeOf(context).width > 700 ? 6 : 3,
                proporcion: 1.18,
                hijos: [
                  Azulejo(
                    icono: Icons.call_rounded,
                    texto: 'Llamar',
                    pintura: Pintura.nopal,
                    onTap: () => _abrir(context, Contacto.llamar(c.telefono)),
                  ),
                  Azulejo(
                    icono: Icons.chat_rounded,
                    texto: 'WhatsApp',
                    pintura: Pintura.agua,
                    onTap: () => _abrir(context, Contacto.whatsApp(c.telefono)),
                  ),
                  Azulejo(
                    key: const Key('cliente_mensaje_rapido'),
                    icono: Icons.quickreply_rounded,
                    texto: 'Mensaje rápido',
                    pintura: Pintura.cempasuchil,
                    onTap: () => context.push(Rutas.mensajesPara(c.id)),
                  ),
                  Azulejo(
                    key: const Key('cliente_agendar'),
                    icono: Icons.event_available_rounded,
                    texto: 'Agendar visita',
                    pintura: Pintura.cielo,
                    onTap: () => context.push(Rutas.visitaNueva(clienteId: c.id)),
                  ),
                  if (c.direccion != null)
                    Azulejo(
                      icono: Icons.map_rounded,
                      texto: 'Cómo llegar',
                      pintura: Pintura.oxido,
                      onTap: () => _abrir(context, Contacto.mapa(c.direccion!)),
                    ),
                  if (esAdmin && !c.archivado)
                    Azulejo(
                      key: const Key('cliente_invitar_app'),
                      icono: Icons.phone_iphone_rounded,
                      texto: 'Invitar a la app',
                      pintura: Pintura.jacaranda,
                      onTap: () => _invitarApp(context, ref, c),
                    ),
                ],
              ),
              if (!c.archivado)
                margen(
                  PrimaryButton(
                    key: const Key('cliente_nueva_cotizacion'),
                    onPressed: () => context.push(Rutas.presupuestoParaCliente(c.id)),
                    icono: Icons.add_rounded,
                    texto: 'Cotizarle algo nuevo',
                  ),
                  arriba: 24,
                ),
              margen(
                Seccion(
                  titulo: 'Datos',
                  child: Column(
                    children: [
                      _Dato(Icons.phone_rounded, c.telefonoFormateado),
                      if (c.correo != null) _Dato(Icons.email_rounded, c.correo!),
                      if (c.direccion != null) _Dato(Icons.place_rounded, c.direccion!),
                      if (c.rfc != null) _Dato(Icons.badge_rounded, 'RFC ${c.rfc}'),
                      if (c.notas.isNotEmpty) _Dato(Icons.notes_rounded, c.notas),
                    ],
                  ),
                ),
              ),
              margen(PuntosResumenCliente(cliente: c), arriba: 22),
              margen(const TituloSeccion('Su calle')),
              const SizedBox(height: 10),
              _Historial(clienteId: c.id),
            ],
          ),
        );
      },
    );
  }
}

/// La pared del cliente: su nombre en letra de barda y, en el guardapolvo,
/// cuánto le has cotizado y vendido.
class _ParedCliente extends ConsumerWidget {
  const _ParedCliente({required this.cliente, required this.pintura});
  final Cliente cliente;
  final Pintura pintura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = Theme.of(context).brightness;
    final t = Theme.of(context).textTheme;
    final tinta = pintura.tinta(b), tintaZoclo = pintura.tintaZoclo(b);
    final c = cliente;
    final lista = ref.watch(_historialProvider(c.id)).value ?? const <Presupuesto>[];
    final aceptados = lista.where((p) => p.estado == EstadoPresupuesto.aceptado);
    final vendido = aceptados.fold<int>(0, (s, p) => s + p.totalCentavos);
    Widget cifra(String valor, String etiqueta, {int peso = 1}) => Expanded(
      flex: peso,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(valor, style: t.headlineMedium?.copyWith(color: tintaZoclo)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(etiqueta, style: t.bodySmall?.copyWith(color: tintaZoclo)),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: pintura.muro(b),
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(c.nombre, style: t.displayMedium?.copyWith(color: tinta)),
              const SizedBox(height: 8),
              Text(
                c.archivado
                    ? 'Archivado, cliente desde ${Fechas.corta(c.creadoEn)}'
                    : 'Cliente desde ${Fechas.corta(c.creadoEn)}',
                style: t.titleSmall?.copyWith(color: tinta),
              ),
            ],
          ),
        ),
        Container(
          color: pintura.zoclo(b),
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
          child: Row(
            children: [
              cifra('${lista.length}', 'Cotizadas'),
              const SizedBox(width: 12),
              cifra('${aceptados.length}', 'Aceptadas'),
              const SizedBox(width: 12),
              cifra(Dinero.formatear(vendido), 'Vendido', peso: 2),
            ],
          ),
        ),
      ],
    );
  }
}

/// Todo lo que se le ha cotizado, como las casas de su calle.
class _Historial extends ConsumerWidget {
  const _Historial({required this.clienteId});
  final String clienteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(_historialProvider(clienteId));
    Widget texto(String s) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(s));
    return h.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => texto(Fallo.mensajeDe(e)),
      data: (lista) => lista.isEmpty
          ? texto('Todavía no tiene presupuestos.')
          : Column(
              children: [
                for (final (i, p) in lista.indexed)
                  CasaEnCalle(
                    p,
                    titulo: Dinero.formatear(p.totalCentavos),
                    soloTitulo: true,
                    onTap: () => context.push(Rutas.presupuesto(p.id)),
                    detras: i == 0 ? null : CasaCotizacion.pintura(lista[i - 1]).zoclo(Theme.of(context).brightness),
                    ultima: i == lista.length - 1,
                  ),
              ],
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
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        IconoAzulejo(icono, tamano: 40),
        const SizedBox(width: 14),
        Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodyLarge)),
      ],
    ),
  );
}

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/usuarios_repositorio.dart';
import '../domain/usuario.dart';

final _usuariosProvider = StreamProvider.autoDispose<List<UsuarioNegocio>>(
  (ref) => ref.watch(usuariosRepositorioProvider).usuarios(),
);
final _invitacionesProvider = StreamProvider.autoDispose<List<Invitacion>>(
  (ref) => ref.watch(usuariosRepositorioProvider).invitacionesPendientes(),
);

/// Muestra el código de una invitación para copiarlo o compartirlo por
/// WhatsApp. Se usa al invitar a un socio y al invitar a un cliente.
Future<void> mostrarInvitacion(BuildContext context, Invitacion inv) {
  final esCliente = inv.rol == Rol.cliente;
  final texto = esCliente
      ? 'Hola${(inv.clienteNombre ?? '').isEmpty ? '' : ' ${inv.clienteNombre}'}, en '
            '${inv.negocioNombre} ya puedes ver tus cotizaciones, aceptarlas y seguir tu '
            'trabajo desde la app Vidrín Cotiza. Instálala, elige "Tengo un código '
            'de invitación" y escribe: ${inv.codigo} (vence el ${Fechas.corta(inv.vence)}).'
      : 'Te invito a ${inv.negocioNombre} en Vidrín Cotiza. '
            'Instala la app, elige "Tengo un código de invitación" y escribe: '
            '${inv.codigo} (vence el ${Fechas.corta(inv.vence)}).';
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(esCliente ? 'Invitación para tu cliente' : 'Código de invitación'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SelectableText(
            inv.codigo,
            key: const Key('codigo_invitacion'),
            style: Theme.of(ctx).textTheme.displaySmall?.copyWith(letterSpacing: 6),
          ),
          const SizedBox(height: 8),
          Text('${inv.rol.etiqueta}, vence el ${Fechas.corta(inv.vence)}, un solo uso'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Clipboard.setData(ClipboardData(text: inv.codigo)),
          child: const Text('Copiar'),
        ),
        FilledButton.icon(
          onPressed: () => SharePlus.instance.share(ShareParams(text: texto)),
          icon: const Icon(Icons.share_rounded),
          label: const Text('Compartir'),
        ),
      ],
    ),
  );
}

/// Usuarios del negocio (solo administrador): socios administradores y
/// clientes con cuenta. Aquí se invita a otro administrador; a un cliente se
/// le invita desde su ficha (Clientes › el cliente › Invitar a la app).
class UsuariosPantalla extends ConsumerWidget {
  const UsuariosPantalla({super.key});

  Future<void> _invitarSocio(BuildContext context, WidgetRef ref) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Invitar a otro administrador',
      mensaje:
          'Tendrá acceso total: costos, precios, reportes y usuarios. '
          'Para darle acceso a un cliente, ábrelo en Clientes y toca "Invitar a la app".',
      aceptar: 'Crear código',
    );
    if (!ok || !context.mounted) return;
    try {
      final inv = await ref
          .read(usuariosRepositorioProvider)
          .invitar(rol: Rol.administrador, negocioNombre: ref.read(configuracionActualProvider).nombre);
      if (context.mounted) await mostrarInvitacion(context, inv);
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Future<void> _cambiarActivo(BuildContext context, WidgetRef ref, UsuarioNegocio u) async {
    final activar = !u.activo;
    final ok = await Avisos.confirmar(
      context,
      titulo: activar ? 'Activar cuenta' : 'Desactivar cuenta',
      mensaje: activar
          ? '${u.nombre} podrá volver a entrar.'
          : '${u.nombre} ya no podrá ver ni cambiar nada hasta que la actives.',
      aceptar: activar ? 'Activar' : 'Desactivar',
      destructivo: !activar,
    );
    if (!ok || !context.mounted) return;
    try {
      await ref.read(usuariosRepositorioProvider).cambiarActivo(u, activo: activar);
      if (context.mounted) Avisos.snack(context, activar ? 'Cuenta activada' : 'Cuenta desactivada');
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Widget _fila(BuildContext context, WidgetRef ref, UsuarioNegocio u, String? yo) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: Opacity(opacity: u.activo ? 1 : 0.45, child: AvatarIniciales(u.nombre, tamano: 52)),
    title: Text(u.uid == yo ? '${u.nombre} (tú)' : u.nombre),
    subtitle: Text('${u.correo}\n${u.rol.etiqueta}${u.activo ? '' : ', desactivado'}'),
    isThreeLine: true,
    trailing: u.uid == yo ? null : Switch(value: u.activo, onChanged: (_) => _cambiarActivo(context, ref, u)),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yo = ref.watch(sesionActualProvider).uid;
    final usuarios = ref.watch(_usuariosProvider);
    final invitaciones = ref.watch(_invitacionesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(),
      floatingActionButton: BotonFlotante(
        heroTag: 'fab_usuarios',
        onPressed: () => _invitarSocio(context, ref),
        icono: Icons.person_add_alt_1_rounded,
        texto: 'Invitar socio',
      ),
      body: usuarios.when(
        loading: () => const ListaEsqueleto(),
        error: (e, _) => EstadoVacio(icono: Icons.error_rounded, titulo: Fallo.mensajeDe(e)),
        data: (lista) => ListView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, Espacios.finalDeLista(context, extra: 96)),
          children: [
            Portada(
              icono: Icons.group_rounded,
              titulo: 'Usuarios',
              subtitulo: 'Quién entra a la app de tu negocio',
              datos: [
                DatoPortada(
                  '${lista.where((u) => u.rol == Rol.administrador).length}',
                  'Socios',
                  icono: Icons.admin_panel_settings_rounded,
                ),
                DatoPortada(
                  '${lista.where((u) => u.rol == Rol.cliente).length}',
                  'Clientes',
                  icono: Icons.person_rounded,
                ),
                DatoPortada('${invitaciones.length}', 'Invitaciones', icono: Icons.vpn_key_rounded),
              ],
            ),
            const SizedBox(height: 32),
            Seccion(
              titulo: 'Administradores',
              child: Column(
                children: [
                  for (final u in lista)
                    if (u.rol == Rol.administrador) _fila(context, ref, u, yo),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Seccion(
              titulo: 'Clientes con cuenta',
              child: !lista.any((u) => u.rol == Rol.cliente)
                  ? const Text('Ningún cliente usa la app todavía. Invítalos desde su ficha en Clientes.')
                  : Column(
                      children: [
                        for (final u in lista)
                          if (u.rol == Rol.cliente) _fila(context, ref, u, yo),
                      ],
                    ),
            ),
            if (invitaciones.isNotEmpty) ...[
              const SizedBox(height: 28),
              Seccion(
                titulo: 'Invitaciones sin usar',
                child: Column(
                  children: [
                    for (final i in invitaciones)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const IconoAzulejo(Icons.vpn_key_rounded, tamano: 48),
                        // El código en letra grande: se dicta por teléfono.
                        title: Text(
                          i.codigo,
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(letterSpacing: 2.5),
                        ),
                        subtitle: Text(
                          i.vigente()
                              ? '${i.rol.etiqueta}${(i.clienteNombre ?? '').isEmpty ? '' : ' para ${i.clienteNombre}'}'
                                    ', vence el ${Fechas.corta(i.vence)}'
                              : 'Vencido',
                        ),
                        trailing: IconButton(
                          tooltip: 'Cancelar invitación',
                          icon: const Icon(Icons.delete_rounded),
                          onPressed: () => ref.read(usuariosRepositorioProvider).cancelarInvitacion(i.codigo),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

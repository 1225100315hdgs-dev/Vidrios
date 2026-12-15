import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import '../data/usuarios_repositorio.dart';
import '../domain/usuario.dart';

final _usuariosProvider = StreamProvider.autoDispose<List<UsuarioNegocio>>(
    (ref) => ref.watch(usuariosRepositorioProvider).usuarios());
final _invitacionesProvider = StreamProvider.autoDispose<List<Invitacion>>(
    (ref) => ref.watch(usuariosRepositorioProvider).invitacionesPendientes());

/// Usuarios del negocio (solo administrador): invitar con código,
/// cambiar rol y activar o desactivar.
class UsuariosPantalla extends ConsumerWidget {
  const UsuariosPantalla({super.key});

  Future<void> _invitar(BuildContext context, WidgetRef ref) async {
    final rol = await showDialog<Rol>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('¿Qué rol tendrá?'),
        children: [
          for (final r in Rol.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(r == Rol.empleado
                    ? 'Empleado: cotiza y consulta; no ve costos ni cambia precios'
                    : 'Administrador: acceso total'),
              ),
            ),
        ],
      ),
    );
    if (rol == null || !context.mounted) return;
    try {
      final inv = await ref.read(usuariosRepositorioProvider).invitar(
          rol: rol, negocioNombre: ref.read(configuracionActualProvider).nombre);
      if (!context.mounted) return;
      final texto = 'Te invito a ${inv.negocioNombre} en Vidrio Presupuestos. '
          'Instala la app, elige "Tengo un código de invitación" y escribe: '
          '${inv.codigo} (vence el ${Fechas.corta(inv.vence)}).';
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Código de invitación'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SelectableText(inv.codigo,
                style: Theme.of(ctx).textTheme.displaySmall?.copyWith(letterSpacing: 6)),
            const SizedBox(height: 8),
            Text('${inv.rol.etiqueta} · vence el ${Fechas.corta(inv.vence)} · un solo uso'),
          ]),
          actions: [
            TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: inv.codigo)),
              child: const Text('Copiar'),
            ),
            FilledButton.icon(
              onPressed: () => SharePlus.instance.share(ShareParams(text: texto)),
              icon: const Icon(Icons.share_outlined),
              label: const Text('Compartir'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Future<void> _editar(BuildContext context, WidgetRef ref, UsuarioNegocio u) async {
    var rol = u.rol;
    var activo = u.activo;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: Text(u.nombre),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton<Rol>(
              segments: [
                for (final r in Rol.values) ButtonSegment(value: r, label: Text(r.etiqueta)),
              ],
              selected: {rol},
              onSelectionChanged: (s) => set(() => rol = s.first),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Cuenta activa'),
              subtitle: const Text('Si se desactiva, no puede leer ni escribir'),
              value: activo,
              onChanged: (v) => set(() => activo = v),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(usuariosRepositorioProvider)
          .cambiarRolYEstado(u, rol: rol, activo: activo);
      if (context.mounted) Avisos.snack(context, 'Permisos actualizados');
    } catch (e) {
      if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final yo = ref.watch(sesionActualProvider).uid;
    final usuarios = ref.watch(_usuariosProvider);
    final invitaciones = ref.watch(_invitacionesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: const Text('Usuarios')),
      floatingActionButton: BotonFlotante(
          heroTag: 'fab_usuarios',
          onPressed: () => _invitar(context, ref),
          icono: Icons.person_add_alt_1_rounded,
          texto: 'Invitar',
        ),
      body: usuarios.when(
        loading: () => const ListaEsqueleto(),
        error: (e, _) =>
            EstadoVacio(icono: Icons.error_outline, titulo: Fallo.mensajeDe(e)),
        data: (lista) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            for (final u in lista)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(u.rol == Rol.administrador
                      ? Icons.admin_panel_settings_outlined
                      : Icons.person_outline),
                  title: Text(u.uid == yo ? '${u.nombre} (tú)' : u.nombre),
                  subtitle: Text(
                      '${u.correo}\n${u.rol.etiqueta}${u.activo ? '' : ' · DESACTIVADO'}'),
                  isThreeLine: true,
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _editar(context, ref, u),
                ),
              ),
            if (invitaciones.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Invitaciones sin usar', style: Theme.of(context).textTheme.titleMedium),
              for (final i in invitaciones)
                ListTile(
                  leading: const Icon(Icons.vpn_key_outlined),
                  title: Text(i.codigo, style: const TextStyle(letterSpacing: 3)),
                  subtitle: Text(i.vigente()
                      ? '${i.rol.etiqueta} · vence el ${Fechas.corta(i.vence)}'
                      : 'Vencido'),
                  trailing: IconButton(
                    tooltip: 'Cancelar invitación',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        ref.read(usuariosRepositorioProvider).cancelarInvitacion(i.codigo),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/csv.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../auth/data/auth_repositorio.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';

/// Flujo "Eliminar mi cuenta" (exigido por Google Play).
/// - Empleado: sale del negocio y borra su cuenta.
/// - Administrador (dueño): se ofrece exportar los datos y se borra TODO el
///   negocio, sus datos y su usuario de Firebase Auth.
Future<void> iniciarEliminacionCuenta(BuildContext context, WidgetRef ref) async {
  final sesion = ref.read(sesionActualProvider);
  final esAdmin = sesion.esAdmin;

  final continuar = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Eliminar mi cuenta'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(esAdmin
              ? 'Eres el administrador: se borrará TODO el negocio (clientes, '
                  'catálogo, presupuestos, ventas y usuarios). Esta acción no '
                  'se puede deshacer.'
              : 'Saldrás de tu vidriería y se borrará tu cuenta. Los '
                  'presupuestos que hiciste se quedan en el negocio.'),
          if (esAdmin) ...[
            const SizedBox(height: 12),
            const Text('Antes, exporta tus datos:'),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => exportarClientesCsv(ctx, ref),
              icon: const Icon(Icons.download_outlined),
              label: const Text('Exportar clientes (CSV)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => exportarPresupuestosCsv(ctx, ref),
              icon: const Icon(Icons.download_outlined),
              label: const Text('Exportar presupuestos (CSV)'),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  if (continuar != true || !context.mounted) return;

  final contrasena = await _pedirContrasena(context);
  if (contrasena == null || !context.mounted) return;

  final progreso = ValueNotifier<String>('Verificando…');
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: ValueListenableBuilder<String>(
          valueListenable: progreso,
          builder: (_, paso, _) => Row(children: [
            const SizedBox(
                width: 24, height: 24, child: CircularProgressIndicator()),
            const SizedBox(width: 16),
            Expanded(child: Text(paso)),
          ]),
        ),
      ),
    ),
  );
  try {
    await ref.read(authRepositorioProvider).eliminarCuenta(
          contrasena: contrasena,
          sesion: sesion,
          alAvanzar: (p) => progreso.value = p,
        );
    // La sesión termina sola; el router regresa al login.
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No se pudo eliminar la cuenta'),
          content: Text(Fallo.mensajeDe(e)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Entendido')),
          ],
        ),
      );
    }
  } finally {
    progreso.dispose();
  }
}

Future<String?> _pedirContrasena(BuildContext context) {
  final ctrl = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Confirma con tu contraseña'),
      content: TextField(
        controller: ctrl,
        obscureText: true,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Contraseña'),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () =>
              Navigator.pop(ctx, ctrl.text.isEmpty ? null : ctrl.text),
          child: const Text('Eliminar definitivamente'),
        ),
      ],
    ),
  );
}

Future<void> _compartirCsv(String nombre, List<String> enc, List<List<Object?>> filas) =>
    SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(Csv.bytes(enc, filas), name: nombre, mimeType: 'text/csv'),
      ],
    ));

Future<void> exportarClientesCsv(BuildContext context, WidgetRef ref) async {
  final lista = await ref
      .read(clientesRepositorioProvider)
      .clientes(incluirArchivados: true)
      .first;
  await _compartirCsv(
    'clientes.csv',
    ['Nombre', 'Teléfono', 'Correo', 'Dirección', 'RFC', 'Notas', 'Archivado', 'Registro'],
    [
      for (final c in lista)
        [
          c.nombre,
          c.telefono,
          c.correo ?? '',
          c.direccion ?? '',
          c.rfc ?? '',
          c.notas,
          c.archivado ? 'Sí' : 'No',
          Fechas.corta(c.creadoEn),
        ],
    ],
  );
}

Future<void> exportarPresupuestosCsv(BuildContext context, WidgetRef ref) async {
  final lista = await ref.read(presupuestosRepositorioProvider).todos().first;
  await _compartirCsv(
    'presupuestos.csv',
    ['Folio', 'Fecha', 'Cliente', 'Teléfono', 'Tipo de trabajo', 'Estado', 'Total', 'Elaboró'],
    [
      for (final p in lista)
        [
          p.folio,
          Fechas.corta(p.fecha),
          p.clienteNombre,
          p.clienteTelefono,
          p.tipoTrabajo.etiqueta,
          p.estadoEfectivo().etiqueta,
          Dinero.aTextoPlano(p.totalCentavos),
          p.creadoPorNombre,
        ],
    ],
  );
}

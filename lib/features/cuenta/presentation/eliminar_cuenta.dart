import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/csv.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../auth/data/auth_repositorio.dart';
import '../../clientes/data/clientes_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';

/// Flujo "Eliminar mi cuenta" (exigido por Google Play).
/// - Socio o cliente: sale del negocio y borra su cuenta.
/// - Administrador (dueño): se ofrece exportar los datos y se borra TODO el
///   negocio, sus datos y su usuario de Firebase Auth.
Future<void> iniciarEliminacionCuenta(BuildContext context, WidgetRef ref) async {
  final sesion = ref.read(sesionActualProvider);
  // Un socio también es administrador, pero al irse no se borra el negocio.
  final bool esDueno;
  try {
    esDueno = await ref.read(authRepositorioProvider).esDueno(sesion);
  } catch (e) {
    if (context.mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    return;
  }
  if (!context.mounted) return;

  final continuar = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      scrollable: true,
      title: const Text('Eliminar mi cuenta'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            esDueno
                ? 'Registraste esta vidriería: se borrará TODO el negocio '
                      '(clientes, catálogo, cotizaciones, ventas, pagos y '
                      'usuarios). Esta acción no se puede deshacer.'
                : sesion.negocioId == null
                ? 'Se borrará tu cuenta. Esta acción no se puede deshacer.'
                : sesion.esCliente
                ? 'Se borrará tu cuenta y ya no verás tus cotizaciones en la '
                      'app. La vidriería conserva las que te hizo.'
                : 'Saldrás de la vidriería y se borrará tu cuenta. Las '
                      'cotizaciones que hiciste se quedan en el negocio.',
          ),
          if (esDueno) ...[
            const SizedBox(height: 12),
            const Text('Antes, exporta tus datos:'),
            const SizedBox(height: 8),
            SecondaryButton(
              onPressed: () => exportarClientesCsv(ctx, ref),
              icono: Iconos.descargar,
              texto: 'Exportar clientes (CSV)',
            ),
            const SizedBox(height: 8),
            SecondaryButton(
              onPressed: () => exportarPresupuestosCsv(ctx, ref),
              icono: Iconos.descargar,
              texto: 'Exportar presupuestos (CSV)',
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
            foregroundColor: Theme.of(ctx).colorScheme.onError,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continuar'),
        ),
      ],
    ),
  );
  if (continuar != true || !context.mounted) return;

  final contrasena = await _pedirContrasena(context);
  if (contrasena == null || !context.mounted) return;

  // Se toman antes: al terminar, esta pantalla ya no existe.
  final notificaciones = Notificaciones.instancia;
  final prefs = ref.read(preferenciasProvider);
  final repo = ref.read(authRepositorioProvider);
  final progreso = ValueNotifier<String>('Verificando');
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        scrollable: true,
        content: ValueListenableBuilder<String>(
          valueListenable: progreso,
          builder: (_, paso, _) => Row(
            children: [
              const SizedBox(width: 24, height: 24, child: CircularProgressIndicator()),
              const SizedBox(width: 16),
              Expanded(child: Text(paso)),
            ],
          ),
        ),
      ),
    ),
  );
  try {
    await repo.eliminarCuenta(contrasena: contrasena, sesion: sesion, alAvanzar: (p) => progreso.value = p);
    // La sesión termina sola; el router regresa al login. En el teléfono no
    // queda nada: ni recordatorios ni lo guardado de esa vidriería.
    await notificaciones.salir(prefs);
    for (final k in prefs?.getKeys().toList() ?? const <String>[]) {
      if ([sesion.negocioId, sesion.uid].any((id) => id != null && k.contains(id))) await prefs!.remove(k);
    }
  } catch (e) {
    if (context.mounted) {
      Navigator.of(context, rootNavigator: true).pop();
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          title: const Text('No se pudo eliminar la cuenta'),
          content: Text(Fallo.mensajeDe(e)),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido'))],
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
      scrollable: true,
      title: const Text('Confirma con tu contraseña'),
      content: TextField(
        controller: ctrl,
        obscureText: true,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Contraseña'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, ctrl.text.isEmpty ? null : ctrl.text),
          child: const Text('Eliminar definitivamente'),
        ),
      ],
    ),
  );
}

Future<void> _compartirCsv(String nombre, List<String> enc, List<List<Object?>> filas) => SharePlus.instance.share(
  ShareParams(
    files: [XFile.fromData(Csv.bytes(enc, filas), name: nombre, mimeType: 'text/csv')],
  ),
);

Future<void> exportarClientesCsv(BuildContext context, WidgetRef ref) async {
  final lista = await ref.read(clientesRepositorioProvider).clientes(incluirArchivados: true).first;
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

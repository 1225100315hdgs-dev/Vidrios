import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/notificaciones/notificaciones.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../auth/data/auth_repositorio.dart';
import '../../configuracion/data/configuracion_repositorio.dart';
import 'eliminar_cuenta.dart';

/// Perfil: consultar y editar el nombre, ver correo y rol, documentos
/// legales, cerrar sesión y eliminar la cuenta.
class MiCuentaPantalla extends ConsumerStatefulWidget {
  const MiCuentaPantalla({super.key});

  @override
  ConsumerState<MiCuentaPantalla> createState() => _MiCuentaState();
}

class _MiCuentaState extends ConsumerState<MiCuentaPantalla> {
  final _form = GlobalKey<FormState>();
  late final _nombre =
      TextEditingController(text: ref.read(sesionActualProvider).nombre ?? '');
  bool _guardando = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    setState(() => _guardando = true);
    try {
      await ref
          .read(authRepositorioProvider)
          .actualizarMiNombre(ref.read(sesionActualProvider), _nombre.text);
      if (mounted) Avisos.snack(context, 'Nombre actualizado');
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sesionActualProvider);
    final negocio = ref.watch(configuracionActualProvider).nombre;
    return Scaffold(
      appBar: AppBar(title: const Text('Mi cuenta')),
      body: Form(
        key: _form,
        child: ListView(
          padding: Espacios.lista(context, const EdgeInsets.all(16)),
          children: [
            GlassCard(
              degradado: CristalTheme.of(context).encabezado,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
              child: Builder(builder: (context) {
                final cs = Theme.of(context).colorScheme;
                final t = Theme.of(context).textTheme;
                final sobre = cs.brightness == Brightness.dark ? cs.onSurface : cs.onPrimary;
                return Column(children: [
                  AvatarIniciales(s.nombre ?? s.correo ?? '', tamano: 76),
                  const SizedBox(height: 10),
                  Text(s.nombre ?? '', style: t.titleLarge?.copyWith(color: sobre, fontWeight: FontWeight.w800)),
                  Text(s.correo ?? '', style: t.bodySmall?.copyWith(color: sobre.withValues(alpha: 0.85))),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: sobre.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                    child: Text('${s.rol?.etiqueta ?? ''} en $negocio', style: t.labelMedium?.copyWith(color: sobre)),
                  ),
                ]);
              }),
            ),
            const SizedBox(height: 16),
            Seccion(
              titulo: 'Perfil',
              icono: Icons.person_rounded,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.person_outline)),
                  validator: (v) => Validadores.requerido(v, 'El nombre'),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonal(
                    onPressed: _guardando ? null : _guardar,
                    child: const Text('Guardar nombre'),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Seccion(
              titulo: 'Documentos legales',
              icono: Icons.gavel_rounded,
              child: Column(children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const IconoTintado(Icons.privacy_tip_outlined),
                  title: const Text('Aviso de privacidad'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Rutas.privacidad),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: const IconoTintado(Icons.gavel_outlined),
                  title: const Text('Términos y condiciones'),
                  subtitle: const Text('Aceptados versión $versionDocumentosLegales'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(Rutas.terminos),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Seccion(
              titulo: 'Sesión',
              icono: Icons.lock_rounded,
              child: Column(children: [
            ListTile(
              leading: const IconoTintado(Icons.logout),
              title: const Text('Cerrar sesión'),
              onTap: () async {
                final ok = await Avisos.confirmar(context,
                    titulo: 'Cerrar sesión',
                    mensaje: '¿Quieres salir de la app?',
                    aceptar: 'Salir');
                if (!ok) return;
                if (ref.read(modoDemoProvider)) {
                  ref.read(modoDemoProvider.notifier).salir();
                  return;
                }
                await Notificaciones.instancia.salir(ref.read(preferenciasProvider));
                await ref.read(authRepositorioProvider).cerrarSesion();
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_forever_outlined,
                  color: Theme.of(context).colorScheme.error),
              title: Text('Eliminar mi cuenta',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
              subtitle: Text(s.esAdmin
                  ? 'Borra tu cuenta y todo el negocio'
                  : 'Borra tu cuenta y te saca de la vidriería'),
              onTap: () => iniciarEliminacionCuenta(context, ref),
            ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

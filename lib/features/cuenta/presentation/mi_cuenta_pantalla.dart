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
import '../../../core/widgets/portada.dart';
import '../../../core/theme/fachada_theme.dart';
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
  late final _nombre = TextEditingController(text: ref.read(sesionActualProvider).nombre ?? '');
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
      await ref.read(authRepositorioProvider).actualizarMiNombre(ref.read(sesionActualProvider), _nombre.text);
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
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 4, 20, 24)),
          children: [
            Portada(
              icono: Icons.person_rounded,
              pintura: FachadaTheme.of(context).pintura,
              titulo: s.nombre ?? s.correo ?? 'Tu cuenta',
              subtitulo: '${s.correo ?? ''}\n${s.rol?.etiqueta ?? ''} en $negocio',
            ),
            const SizedBox(height: 32),
            Seccion(
              titulo: 'Perfil',
              icono: Icons.person_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nombre,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nombre', prefixIcon: Icon(Icons.person_rounded)),
                    validator: (v) => Validadores.requerido(v, 'El nombre'),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar nombre')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Seccion(
              titulo: 'Documentos legales',
              icono: Icons.gavel_rounded,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const IconoAzulejo(Icons.privacy_tip_rounded),
                    title: const Text('Aviso de privacidad'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(Rutas.privacidad),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const IconoAzulejo(Icons.gavel_rounded),
                    title: const Text('Términos y condiciones'),
                    subtitle: const Text('Aceptados versión $versionDocumentosLegales'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(Rutas.terminos),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Seccion(
              titulo: 'Sesión',
              icono: Icons.lock_rounded,
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const IconoAzulejo(Icons.logout_rounded),
                    title: const Text('Cerrar sesión'),
                    onTap: () async {
                      final ok = await Avisos.confirmar(
                        context,
                        titulo: 'Cerrar sesión',
                        mensaje: '¿Quieres salir de la app?',
                        aceptar: 'Salir',
                      );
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
                    contentPadding: EdgeInsets.zero,
                    leading: IconoAzulejo(Icons.delete_forever_rounded, color: Theme.of(context).colorScheme.error),
                    title: Text('Eliminar mi cuenta', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    subtitle: Text(
                      s.esAdmin ? 'Borra tu cuenta y todo el negocio' : 'Borra tu cuenta y te saca de la vidriería',
                    ),
                    onTap: () => iniciarEliminacionCuenta(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

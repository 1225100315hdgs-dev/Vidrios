import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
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
import '../../../core/widgets/encabezado.dart';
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
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
          children: [
            Encabezado(
              titulo: s.nombre ?? s.correo ?? 'Tu cuenta',
              subtitulo: '${s.correo ?? ''}\n${s.rol?.etiqueta ?? ''} en $negocio',
              accion: AvatarIniciales(s.nombre ?? s.correo ?? '?', tamano: 64),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Perfil',
              enHoja: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _nombre,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Nombre'),
                      validator: (v) => Validadores.requerido(v, 'El nombre'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: FilledButton(onPressed: _guardando ? null : _guardar, child: const Text('Guardar')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Documentos legales',
              child: HojaFilas(
                hijos: [
                  FilaMenu(
                    icono: Iconos.privacidad,
                    titulo: 'Aviso de privacidad',
                    onTap: () => context.push(Rutas.privacidad),
                  ),
                  FilaMenu(
                    icono: Iconos.terminos,
                    titulo: 'Términos y condiciones',
                    detalle: 'Aceptados versión $versionDocumentosLegales',
                    onTap: () => context.push(Rutas.terminos),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Seccion(
              titulo: 'Sesión',
              child: HojaFilas(
                hijos: [
                  FilaMenu(
                    icono: Iconos.salir,
                    titulo: 'Cerrar sesión',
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
                  FilaMenu(
                    icono: Iconos.borrar,
                    titulo: 'Eliminar mi cuenta',
                    detalle: s.esAdmin
                        ? 'Borra tu cuenta y todo el negocio'
                        : 'Borra tu cuenta y te saca de la vidriería',
                    peligro: true,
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

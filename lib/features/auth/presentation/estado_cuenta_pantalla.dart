import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../cuenta/presentation/cerrar_sesion.dart';
import '../../cuenta/presentation/eliminar_cuenta.dart';
import '../../usuarios/domain/usuario.dart';
import '../data/auth_repositorio.dart';
import 'marco_acceso.dart';

/// Hay sesión de Firebase pero todavía no se puede usar la app:
/// correo sin verificar, cuenta sin vidriería o cuenta desactivada.
class EstadoCuentaPantalla extends ConsumerStatefulWidget {
  const EstadoCuentaPantalla({super.key});

  @override
  ConsumerState<EstadoCuentaPantalla> createState() => _EstadoCuentaPantallaState();
}

class _EstadoCuentaPantallaState extends ConsumerState<EstadoCuentaPantalla> {
  bool _cargando = false;

  Future<void> _ejecutar(Future<void> Function() f, {String? exito}) async {
    if (_cargando) return;
    setState(() => _cargando = true);
    try {
      await f();
      if (mounted && exito != null) Avisos.snack(context, exito);
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _comprobar() => _ejecutar(() async {
    final listo = await ref.read(authRepositorioProvider).comprobarVerificacion();
    if (!listo && mounted) {
      Avisos.snack(
        context,
        'Todavía no aparece verificado. Abre el '
        'enlace del correo y vuelve a intentar.',
      );
    }
  });

  Future<void> _unirse() async {
    final codigo = TextEditingController();
    final nombre = TextEditingController(text: ref.read(firebaseAuthProvider).currentUser?.displayName ?? '');
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Tengo un código'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: codigo,
                textCapitalization: TextCapitalization.characters,
                maxLength: 9, // 8 caracteres (o 9 con un guion)
                decoration: const InputDecoration(labelText: 'Código'),
                validator: (v) => Invitacion.formatoValido(v ?? '') ? null : 'El código tiene 8 letras o números',
              ),
              TextFormField(
                controller: nombre,
                inputFormatters: hasta(120),
                decoration: const InputDecoration(labelText: 'Tu nombre'),
                validator: (v) => Validadores.requerido(v, 'El nombre'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Unirme'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _ejecutar(() => ref.read(authRepositorioProvider).unirseConCodigo(codigo: codigo.text, nombre: nombre.text));
  }

  Future<void> _crearNegocio() async {
    final negocio = TextEditingController();
    final nombre = TextEditingController(text: ref.read(firebaseAuthProvider).currentUser?.displayName ?? '');
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: const Text('Crear mi vidriería'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: negocio,
                inputFormatters: hasta(150),
                decoration: const InputDecoration(labelText: 'Nombre del negocio'),
                validator: (v) => Validadores.requerido(v, 'El nombre'),
              ),
              TextFormField(
                controller: nombre,
                inputFormatters: hasta(120),
                decoration: const InputDecoration(labelText: 'Tu nombre'),
                validator: (v) => Validadores.requerido(v, 'Tu nombre'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(ctx, true);
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _ejecutar(
      () => ref
          .read(authRepositorioProvider)
          .crearNegocioParaUsuarioActual(negocioNombre: negocio.text, nombre: nombre.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sesion = ref.watch(sesionProvider).value;
    final estado = sesion?.estado ?? EstadoSesion.cargando;
    final repo = ref.read(authRepositorioProvider);

    final (IconData icono, String titulo, String texto) = switch (estado) {
      EstadoSesion.correoNoVerificado => (
        Iconos.correo,
        'Verifica tu correo',
        'Te enviamos un enlace a ${sesion?.correo ?? 'tu correo'}. Ábrelo y '
            'después toca "Ya verifiqué".',
      ),
      EstadoSesion.inactivo => (
        Iconos.bloquear,
        'Cuenta desactivada',
        'El administrador de tu vidriería desactivó esta cuenta. Pídele que '
            'la active de nuevo.',
      ),
      _ => (
        Iconos.negocio,
        'Cuenta sin vidriería',
        'Tu cuenta no está ligada a ninguna vidriería. Únete con un código '
            'o crea la tuya.',
      ),
    };

    final botones = <Widget>[
      if (estado == EstadoSesion.correoNoVerificado) ...[
        PrimaryButton(
          key: const Key('estado_ya_verifique'),
          cargando: _cargando,
          onPressed: _comprobar,
          icono: Iconos.correcto,
          texto: 'Ya verifiqué',
        ),
        OutlinedButton.icon(
          onPressed: _cargando
              ? null
              : () => _ejecutar(repo.reenviarVerificacion, exito: 'Te enviamos otro correo de verificación.'),
          icon: const Icon(Iconos.correo),
          label: const Text('Reenviar correo'),
        ),
      ],
      if (estado == EstadoSesion.sinNegocio) ...[
        PrimaryButton(cargando: _cargando, onPressed: _unirse, icono: Iconos.llave, texto: 'Tengo un código'),
        OutlinedButton.icon(
          onPressed: _cargando ? null : _crearNegocio,
          icon: const Icon(Iconos.negocio),
          label: const Text('Crear mi vidriería'),
        ),
        TextButton(
          onPressed: _cargando ? null : () => iniciarEliminacionCuenta(context, ref),
          child: const Text('Eliminar mi cuenta'),
        ),
      ],
      OutlinedButton.icon(
        onPressed: () => cerrarSesion(context, ref, preguntar: false),
        icon: const Icon(Iconos.salir),
        label: const Text('Cerrar sesión'),
      ),
    ];

    return MarcoAcceso(
      icono: icono,
      titulo: titulo,
      subtitulo: texto,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in botones) ...[b, const SizedBox(height: 10)],
          if (_cargando) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

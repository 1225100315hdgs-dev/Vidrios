import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/auth_repositorio.dart';
import 'marco_acceso.dart';

class LoginPantalla extends ConsumerStatefulWidget {
  const LoginPantalla({super.key});

  @override
  ConsumerState<LoginPantalla> createState() => _LoginPantallaState();
}

class _LoginPantallaState extends ConsumerState<LoginPantalla> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  bool _oculta = true;
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    _contrasena.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (_cargando) return; // evita el doble toque
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _cargando = true);
    try {
      await ref
          .read(authRepositorioProvider)
          .iniciarSesion(_correo.text, _contrasena.text);
      // El router lleva al Dashboard en cuanto cambia la sesión.
    } catch (e) {
      if (mounted) setState(() => _error = Fallo.mensajeDe(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return MarcoAcceso(
      titulo: 'Vidrín Cotiza',
      subtitulo: 'Cotiza vidrio en segundos y cobra sin enredos',
      pie: [
        const SizedBox(height: 22),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('¿PRIMERA VEZ AQUÍ?',
              style: t.labelSmall?.copyWith(color: c.onSurfaceVariant, letterSpacing: 1.1)),
        ),
        OpcionAcceso(
          icono: Icons.storefront_rounded,
          titulo: 'Crear cuenta de mi vidriería',
          subtitulo: 'Quedas como administrador',
          onTap: () => context.push(Rutas.registro),
        ),
        const SizedBox(height: 10),
        OpcionAcceso(
          icono: Icons.vpn_key_rounded,
          titulo: 'Tengo un código de invitación',
          subtitulo: 'Te lo dio tu vidriería',
          onTap: () => context.push(Rutas.invitacion),
        ),
        if (ModoDemo.disponible) ...[
          const SizedBox(height: 16),
          TextButton.icon(
            key: const Key('login_demo'),
            onPressed: () => ref.read(modoDemoProvider.notifier).activar(),
            icon: const Icon(Icons.science_rounded),
            label: const Text('Probar sin cuenta (modo demostración)'),
          ),
          Text(
            'Vidriería de ejemplo en este teléfono; los datos se '
            'borran al cerrar la app.',
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ],
        const NotaSegura('Tu contraseña la protege Firebase; la app nunca la guarda.'),
      ],
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('login_correo'),
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  hintText: 'nombre@vidrieria.mx',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: Validadores.correo,
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('login_contrasena'),
                controller: _contrasena,
                obscureText: _oculta,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _entrar(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    icon: Icon(_oculta ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _oculta = !_oculta),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Escribe tu contraseña' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.push(Rutas.recuperar),
                  child: const Text('¿Olvidaste tu contraseña?'),
                ),
              ),
              if (_error != null) AvisoError(_error!, key: const Key('login_error')),
              PrimaryButton(
                key: const Key('login_boton'),
                cargando: _cargando,
                onPressed: _entrar,
                icono: Icons.login_rounded,
                texto: _cargando ? 'Entrando…' : 'Iniciar sesión',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

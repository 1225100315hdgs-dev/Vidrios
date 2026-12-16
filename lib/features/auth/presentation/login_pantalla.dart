import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/demo/modo_demo.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/logo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/auth_repositorio.dart';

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
    final c = Theme.of(context).colorScheme;
    return FondoCristal(
      child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: Espacios.lista(context, const EdgeInsets.all(24)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: LogoApp(tamano: 96)),
                      const SizedBox(height: 16),
                      Text('Vidrio Presupuestos',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text('Inicia sesión para cotizar',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.onSurfaceVariant)),
                      const SizedBox(height: 28),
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
                            tooltip: _oculta
                                ? 'Mostrar contraseña'
                                : 'Ocultar contraseña',
                            icon: Icon(_oculta
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () => setState(() => _oculta = !_oculta),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Escribe tu contraseña'
                            : null,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => context.push(Rutas.recuperar),
                          child: const Text('¿Olvidaste tu contraseña?'),
                        ),
                      ),
                      if (_error != null)
                        Container(
                          key: const Key('login_error'),
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.errorContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(children: [
                            Icon(Icons.error_outline, color: c.onErrorContainer),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(_error!,
                                  style: TextStyle(color: c.onErrorContainer)),
                            ),
                          ]),
                        ),
                      PrimaryButton(
                        key: const Key('login_boton'),
                        cargando: _cargando,
                        onPressed: _entrar,
                        icono: Icons.login_rounded,
                        texto: _cargando ? 'Entrando…' : 'Iniciar sesión',
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => context.push(Rutas.registro),
                        icon: const Icon(Icons.storefront_outlined),
                        label: const Text('Crear cuenta de mi vidriería'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => context.push(Rutas.invitacion),
                        icon: const Icon(Icons.vpn_key_outlined),
                        label: const Text('Tengo un código de invitación'),
                      ),
                      if (ModoDemo.disponible) ...[
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          key: const Key('login_demo'),
                          onPressed: () =>
                              ref.read(modoDemoProvider.notifier).activar(),
                          icon: const Icon(Icons.science_rounded),
                          label: const Text('Probar sin cuenta (modo demostración)'),
                        ),
                        Text(
                          'Vidriería de ejemplo en este teléfono; los datos se '
                          'borran al cerrar la app.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

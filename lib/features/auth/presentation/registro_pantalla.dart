import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/validadores.dart';
import '../../usuarios/domain/usuario.dart';
import '../data/auth_repositorio.dart';

/// Dos modos:
/// - [conCodigo] = false: "Crear cuenta de mi vidriería" (queda como
///   administrador de un negocio nuevo).
/// - [conCodigo] = true: "Tengo un código" (empleado invitado).
class RegistroPantalla extends ConsumerStatefulWidget {
  const RegistroPantalla({super.key, this.conCodigo = false});

  final bool conCodigo;

  @override
  ConsumerState<RegistroPantalla> createState() => _RegistroPantallaState();
}

class _RegistroPantallaState extends ConsumerState<RegistroPantalla> {
  final _form = GlobalKey<FormState>();
  final _negocio = TextEditingController();
  final _codigo = TextEditingController();
  final _nombre = TextEditingController();
  final _correo = TextEditingController();
  final _contrasena = TextEditingController();
  final _confirmar = TextEditingController();
  bool _oculta = true;
  bool _aceptaLegales = false;
  bool _mostrarErrorLegales = false;
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_negocio, _codigo, _nombre, _correo, _contrasena, _confirmar]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _crear() async {
    if (_cargando) return;
    FocusScope.of(context).unfocus();
    final valido = _form.currentState!.validate();
    setState(() {
      _mostrarErrorLegales = !_aceptaLegales;
      _error = null;
    });
    if (!valido || !_aceptaLegales) return;
    setState(() => _cargando = true);
    final repo = ref.read(authRepositorioProvider);
    try {
      if (widget.conCodigo) {
        await repo.crearCuentaConCodigo(
          codigo: _codigo.text,
          nombre: _nombre.text,
          correo: _correo.text,
          contrasena: _contrasena.text,
        );
      } else {
        await repo.registrarNegocio(
          negocioNombre: _negocio.text,
          nombre: _nombre.text,
          correo: _correo.text,
          contrasena: _contrasena.text,
        );
      }
      // El router muestra "Verifica tu correo".
    } catch (e) {
      if (mounted) setState(() => _error = Fallo.mensajeDe(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final codigo = widget.conCodigo;
    return Scaffold(
      appBar: AppBar(
        title: Text(codigo ? 'Tengo un código' : 'Crear cuenta de mi vidriería'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: Espacios.lista(context, const EdgeInsets.all(20)),
            children: [
              Text(
                codigo
                    ? 'Escribe el código de 8 caracteres que te dio el '
                        'administrador de tu vidriería (si eres cliente, viene en su mensaje).'
                    : 'Quedarás como administrador. Después podrás invitar a '
                        'a tus clientes para que vean sus cotizaciones.',
                style: TextStyle(color: c.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              if (codigo)
                TextFormField(
                  key: const Key('registro_codigo'),
                  controller: _codigo,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  maxLength: 9, // 8 caracteres (o 9 con un guion)
                  decoration: const InputDecoration(
                    labelText: 'Código de invitación',
                    hintText: 'K7P2QD',
                    prefixIcon: Icon(Icons.vpn_key_outlined),
                  ),
                  validator: (v) => Invitacion.formatoValido(v ?? '')
                      ? null
                      : 'El código tiene 8 letras o números',
                )
              else
                TextFormField(
                  key: const Key('registro_negocio'),
                  controller: _negocio,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del negocio',
                    hintText: 'Vidriería Cristal',
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                  validator: (v) =>
                      Validadores.requerido(v, 'El nombre del negocio'),
                ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('registro_nombre'),
                controller: _nombre,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: codigo ? 'Tu nombre' : 'Nombre del dueño',
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (v) => Validadores.requerido(v, 'El nombre'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('registro_correo'),
                controller: _correo,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: Validadores.correo,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('registro_contrasena'),
                controller: _contrasena,
                obscureText: _oculta,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  helperText: 'Mínimo 8 caracteres, con letras y números',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
                    icon: Icon(_oculta
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined),
                    onPressed: () => setState(() => _oculta = !_oculta),
                  ),
                ),
                validator: Validadores.contrasena,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('registro_confirmar'),
                controller: _confirmar,
                obscureText: _oculta,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Repite la contraseña',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (v) => v != _contrasena.text
                    ? 'Las contraseñas no coinciden'
                    : null,
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                key: const Key('registro_legales'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _aceptaLegales,
                onChanged: (v) => setState(() {
                  _aceptaLegales = v ?? false;
                  if (_aceptaLegales) _mostrarErrorLegales = false;
                }),
                title: const Text(
                    'Acepto el Aviso de privacidad y los Términos y condiciones'),
                subtitle: _mostrarErrorLegales
                    ? Text('Debes aceptarlos para crear tu cuenta',
                        style: TextStyle(color: c.error))
                    : null,
              ),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    onPressed: () => context.push(Rutas.privacidad),
                    child: const Text('Leer el Aviso de privacidad'),
                  ),
                  TextButton(
                    onPressed: () => context.push(Rutas.terminos),
                    child: const Text('Leer los Términos'),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!,
                    key: const Key('registro_error'),
                    style: TextStyle(color: c.error)),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('registro_boton'),
                onPressed: _cargando ? null : _crear,
                child: _cargando
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : Text(codigo ? 'Crear cuenta y unirme' : 'Crear cuenta'),
              ),
              const SizedBox(height: 8),
              Text(
                'Te enviaremos un correo para verificar tu cuenta antes de '
                'usar la app. Tu contraseña la guarda Firebase de forma '
                'segura; la app nunca la almacena.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

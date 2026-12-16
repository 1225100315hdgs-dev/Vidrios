import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/validadores.dart';
import '../data/auth_repositorio.dart';

class RecuperarPantalla extends ConsumerStatefulWidget {
  const RecuperarPantalla({super.key});

  @override
  ConsumerState<RecuperarPantalla> createState() => _RecuperarPantallaState();
}

class _RecuperarPantallaState extends ConsumerState<RecuperarPantalla> {
  final _form = GlobalKey<FormState>();
  final _correo = TextEditingController();
  bool _cargando = false;
  bool _enviado = false;
  String? _error;

  @override
  void dispose() {
    _correo.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_cargando || !_form.currentState!.validate()) return;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await ref.read(authRepositorioProvider).recuperarContrasena(_correo.text);
      if (mounted) setState(() => _enviado = true);
    } catch (e) {
      if (mounted) setState(() => _error = Fallo.mensajeDe(e));
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar contraseña')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: Espacios.lista(context, const EdgeInsets.all(20)),
            children: [
              if (_enviado) ...[
                Icon(Icons.mark_email_read_outlined, size: 64, color: c.primary),
                const SizedBox(height: 12),
                Text(
                  'Si existe una cuenta con ${_correo.text.trim()}, recibirás un '
                  'enlace para crear una contraseña nueva. Revisa también la '
                  'carpeta de spam.',
                  textAlign: TextAlign.center,
                ),
              ] else ...[
                const Text('Escribe tu correo y te enviaremos un enlace para '
                    'restablecer tu contraseña.'),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: Validadores.correo,
                  onFieldSubmitted: (_) => _enviar(),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: c.error)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _cargando ? null : _enviar,
                  child: Text(_cargando ? 'Enviando…' : 'Enviar enlace'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

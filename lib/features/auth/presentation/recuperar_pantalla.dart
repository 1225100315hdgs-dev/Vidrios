import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/primary_button.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/validadores.dart';
import '../data/auth_repositorio.dart';
import 'marco_acceso.dart';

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
    final t = Theme.of(context).textTheme;
    return MarcoAcceso(
      conVolver: true,
      icono: _enviado ? Icons.mark_email_read_rounded : Icons.lock_reset_rounded,
      titulo: _enviado ? 'Revisa tu correo' : 'Recupera tu acceso',
      subtitulo: _enviado
          ? 'Si existe una cuenta con ${_correo.text.trim()}, recibirás un enlace para '
              'crear una contraseña nueva.'
          : 'Escribe tu correo y te enviaremos un enlace para restablecer tu contraseña.',
      child: _enviado
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Revisa también la carpeta de spam o «Promociones».',
                  textAlign: TextAlign.center,
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  icono: Icons.arrow_back_rounded,
                  texto: 'Volver a entrar',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            )
          : Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  const SizedBox(height: 14),
                  if (_error != null) AvisoError(_error!),
                  PrimaryButton(
                    cargando: _cargando,
                    onPressed: _enviar,
                    icono: Icons.send_rounded,
                    texto: _cargando ? 'Enviando…' : 'Enviar enlace',
                  ),
                ],
              ),
            ),
    );
  }
}

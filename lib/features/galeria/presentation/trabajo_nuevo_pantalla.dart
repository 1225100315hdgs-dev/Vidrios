import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/galeria_repositorio.dart';
import '../domain/trabajo.dart';

/// Alta de un trabajo: título, cliente opcional y dos fotos (antes y
/// después). Las fotos se comprimen en otro hilo antes de guardarlas.
class TrabajoNuevoPantalla extends ConsumerStatefulWidget {
  const TrabajoNuevoPantalla({super.key});

  @override
  ConsumerState<TrabajoNuevoPantalla> createState() => _TrabajoNuevoState();
}

class _TrabajoNuevoState extends ConsumerState<TrabajoNuevoPantalla> {
  final _form = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _cliente = TextEditingController();
  final _descripcion = TextEditingController();
  FotoPreparada? _antes;
  FotoPreparada? _despues;
  String? _procesando; // 'antes' | 'despues'
  bool _guardando = false;

  @override
  void dispose() {
    _titulo.dispose();
    _cliente.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  Future<void> _elegir(String cual, ImageSource origen) async {
    final x = await ImagePicker().pickImage(source: origen, maxWidth: 2048);
    if (x == null || !mounted) return;
    setState(() => _procesando = cual);
    final bytes = await x.readAsBytes();
    final foto = await compute(ProcesadorFoto.preparar, bytes);
    if (!mounted) return;
    setState(() {
      _procesando = null;
      if (foto == null) return;
      if (cual == 'antes') {
        _antes = foto;
      } else {
        _despues = foto;
      }
    });
    if (foto == null) {
      Avisos.snack(context, 'No se pudo leer esa imagen. Prueba con otra.', error: true);
    }
  }

  Future<void> _origen(String cual) async {
    final origen = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const IconoAzulejo(Icons.photo_camera_rounded),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const IconoAzulejo(Icons.photo_library_rounded),
              title: const Text('Elegir de la galería'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (origen != null) await _elegir(cual, origen);
  }

  Future<void> _guardar() async {
    if (_guardando || !_form.currentState!.validate()) return;
    if (_antes == null || _despues == null) {
      Avisos.snack(context, 'Agrega la foto de antes y la de después', error: true);
      return;
    }
    setState(() => _guardando = true);
    try {
      await ref
          .read(galeriaRepositorioProvider)
          .crear(
            titulo: _titulo.text,
            clienteNombre: _cliente.text,
            descripcion: _descripcion.text,
            antes: _antes!,
            despues: _despues!,
          );
      if (!mounted) return;
      Avisos.snack(context, 'Trabajo agregado a la galería');
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    }
  }

  Widget _foto(String cual, String etiqueta, FotoPreparada? foto) {
    final t = Theme.of(context).textTheme;
    final b = Theme.of(context).brightness;
    final pintura = cual == 'antes' ? Pintura.cantera : Pintura.bugambilia;
    final tinta = pintura.tinta(b);
    return Expanded(
      child: Bloque(
        pintura: pintura,
        padding: EdgeInsets.zero,
        onTap: _procesando == null ? () => _origen(cual) : null,
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: _procesando == cual
              ? Center(child: CircularProgressIndicator(color: tinta))
              : foto == null
              ? Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.add_a_photo_rounded, size: 32, color: tinta),
                      const Spacer(),
                      Text(etiqueta, style: t.headlineMedium?.copyWith(color: tinta)),
                      Text('Agregar foto', style: t.bodyMedium?.copyWith(color: tinta)),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    Positioned.fill(child: Image.memory(foto.completa, fit: BoxFit.cover)),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 7, 14, 8),
                        decoration: const ShapeDecoration(color: AppPalette.tinta, shape: StadiumBorder()),
                        child: Text(etiqueta, style: t.labelLarge?.copyWith(color: AppPalette.cal)),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: Form(
        key: _form,
        child: ListView(
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 0, 20, 24)),
          children: [
            Text('Nuevo trabajo', style: t.displaySmall),
            const SizedBox(height: 6),
            Text('Sube una foto de antes y otra de después para presumirlo.', style: t.bodyLarge),
            const SizedBox(height: 20),
            Row(
              children: [
                _foto('antes', 'Antes', _antes),
                const SizedBox(width: 12),
                _foto('despues', 'Después', _despues),
              ],
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _titulo,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Título *', hintText: 'Cancel de baño templado'),
              validator: (v) => Validadores.requerido(v, 'El título'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _cliente,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Cliente (opcional)'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descripcion,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
            ),
            const SizedBox(height: 14),
            Text(
              'Las fotos se comprimen para guardarse gratis en Firestore. '
              'Pide permiso al cliente antes de mostrar su casa.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 14),
        child: PrimaryButton(
          texto: 'Guardar en la galería',
          icono: Icons.check_rounded,
          cargando: _guardando,
          onPressed: _procesando == null ? _guardar : null,
        ),
      ),
    );
  }
}

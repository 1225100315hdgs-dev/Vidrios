import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/imagen.dart';
import '../../../core/utilidades/limites.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/validadores.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/hoja.dart';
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
    final x = await elegirImagen(context, origen);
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
              leading: const Icon(Iconos.camara),
              title: const Text('Tomar foto'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Iconos.galeria),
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
    final k = Showroom.of(context);
    return Expanded(
      child: Hoja(
        padding: EdgeInsets.zero,
        onTap: _procesando == null ? () => _origen(cual) : null,
        canto: k.vidrio,
        avance: foto == null ? 0 : 1,
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: _procesando == cual
              ? const Center(child: CircularProgressIndicator())
              : foto == null
              ? Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Iconos.camara, size: 30, color: k.tenue),
                    const SizedBox(height: 10),
                    Text(etiqueta, style: t.titleMedium),
                    Text('Agregar foto', style: t.bodySmall?.copyWith(color: k.tenue)),
                  ],
                )
              : Stack(
                  children: [
                    Positioned.fill(child: Image.memory(foto.completa, fit: BoxFit.cover)),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 5, 12, 6),
                        decoration: const ShapeDecoration(color: Color(0xCC0B1411), shape: StadiumBorder()),
                        child: Text(etiqueta, style: t.labelMedium?.copyWith(color: AppPalette.blanco)),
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
    final k = Showroom.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo trabajo')),
      body: Form(
        key: _form,
        child: ListView(
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 0, 16, 24)),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Sube una foto de antes y otra de después para presumirlo.',
                style: t.bodyMedium?.copyWith(color: k.tenue),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _foto('antes', 'Antes', _antes),
                const SizedBox(width: 12),
                _foto('despues', 'Después', _despues),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _titulo,
              inputFormatters: hasta(120),
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Título *', hintText: 'Cancel de baño templado'),
              validator: (v) => Validadores.requerido(v, 'El título'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _cliente,
              inputFormatters: hasta(150),
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Cliente (opcional)'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descripcion,
              inputFormatters: hasta(1000),
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Descripción (opcional)'),
            ),
            const SizedBox(height: 14),
            Text(
              'Las fotos se comprimen para guardarse gratis en Firestore. '
              'Pide permiso al cliente antes de mostrar su casa.',
              style: t.bodySmall?.copyWith(color: k.tenue),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 14),
        child: PrimaryButton(
          texto: 'Guardar en la galería',
          icono: Iconos.listo,
          cargando: _guardando,
          onPressed: _procesando == null ? _guardar : null,
        ),
      ),
    );
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/shimmer.dart';
import '../domain/procesador_foto.dart';
import '../data/fotos_medidas_repositorio.dart';

/// Fotos de la medida de una pieza: tomar con la cámara o elegir de la
/// galería, ver en grande y quitar. Si [onCambio] es null, solo se muestran.
class FotosMedida extends ConsumerStatefulWidget {
  const FotosMedida({
    super.key,
    required this.fotos,
    this.onCambio,
    this.maximo = 6,
    this.titulo = 'Fotos de la medida',
  });

  final List<String> fotos;
  final ValueChanged<List<String>>? onCambio;
  final int maximo;

  /// Título del visor a pantalla completa.
  final String titulo;

  @override
  ConsumerState<FotosMedida> createState() => _FotosMedidaState();
}

class _FotosMedidaState extends ConsumerState<FotosMedida> {
  bool _procesando = false;

  bool get _editable => widget.onCambio != null;

  Future<void> _agregar(ImageSource origen) async {
    final x = await ImagePicker().pickImage(source: origen, maxWidth: 2048);
    if (x == null || !mounted) return;
    setState(() => _procesando = true);
    try {
      final foto = await compute(ProcesadorFoto.preparar, await x.readAsBytes());
      if (foto == null) {
        if (mounted) {
          Avisos.snack(context, 'No se pudo leer esa imagen. Prueba con otra.', error: true);
        }
        return;
      }
      final id = await ref.read(fotosMedidasRepositorioProvider).guardar(foto);
      widget.onCambio!([...widget.fotos, id]);
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _procesando = false);
    }
  }

  Future<void> _quitar(String id) async {
    final ok = await Avisos.confirmar(
      context,
      titulo: 'Quitar foto',
      mensaje: 'La foto ya no aparecerá en esta cotización.',
      aceptar: 'Quitar',
      destructivo: true,
    );
    if (ok) widget.onCambio!([...widget.fotos]..remove(id));
  }

  void _ver(int inicial) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _VisorFotos(fotos: widget.fotos, inicial: inicial, titulo: widget.titulo),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final lleno = widget.fotos.length >= widget.maximo;
    Widget agregar(IconData icono, String texto, ImageSource origen, Key key) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: c.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: key,
          onTap: _procesando || lleno ? null : () => _agregar(origen),
          child: SizedBox(
            width: 92,
            height: 84,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icono, color: c.onSurface, size: 26),
                const SizedBox(height: 5),
                Text(texto, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelMedium),
              ],
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      height: 84,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          if (_editable && !lleno) ...[
            agregar(Icons.photo_camera_rounded, 'Tomar foto', ImageSource.camera, const Key('foto_medida_camara')),
            agregar(Icons.photo_library_rounded, 'Galería', ImageSource.gallery, const Key('foto_medida_galeria')),
          ],
          if (_procesando)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Shimmer(child: SkeletonBox(ancho: 84, alto: 84, radio: 20)),
            ),
          for (var i = 0; i < widget.fotos.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                children: [
                  _Miniatura(id: widget.fotos[i], onTap: () => _ver(i)),
                  if (_editable)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _quitar(widget.fotos[i]),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 6, 6, 14),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(color: AppPalette.tinta, borderRadius: BorderRadius.circular(9)),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: AppPalette.cal,
                              semanticLabel: 'Quitar foto',
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (!_editable && widget.fotos.isEmpty)
            Center(
              child: Text('Sin fotos', style: TextStyle(color: c.onSurfaceVariant)),
            ),
        ],
      ),
    );
  }
}

class _Miniatura extends ConsumerWidget {
  const _Miniatura({required this.id, required this.onTap});
  final String id;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mini = ref.watch(miniaturaMedidaProvider(id));
    final c = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Ver foto de la medida',
      child: GestureDetector(
        onTap: onTap,
        child: Hero(
          tag: 'foto_medida_$id',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              width: 84,
              height: 84,
              child: switch (mini) {
                AsyncData(:final value?) => Image.memory(base64Decode(value), fit: BoxFit.cover, gaplessPlayback: true),
                AsyncLoading() => const Shimmer(child: SkeletonBox(ancho: 84, alto: 84, radio: 20)),
                _ => ColoredBox(
                  color: c.surfaceContainerHighest,
                  child: Icon(Icons.broken_image_rounded, color: c.onSurfaceVariant),
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Visor a pantalla completa con zoom (pellizcar) y deslizar entre fotos.
class _VisorFotos extends StatelessWidget {
  const _VisorFotos({required this.fotos, required this.inicial, required this.titulo});
  final List<String> fotos;
  final int inicial;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$titulo (${fotos.length})')),
      body: PageView.builder(
        controller: PageController(initialPage: inicial),
        itemCount: fotos.length,
        itemBuilder: (context, i) => _FotoGrande(id: fotos[i]),
      ),
    );
  }
}

class _FotoGrande extends ConsumerWidget {
  const _FotoGrande({required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final completa = ref.watch(fotoMedidaCompletaProvider(id)).value;
    final mini = ref.watch(miniaturaMedidaProvider(id)).value;
    final datos = completa ?? mini;
    return Center(
      child: datos == null
          ? const CircularProgressIndicator()
          : InteractiveViewer(
              maxScale: 5,
              child: Hero(
                tag: 'foto_medida_$id',
                child: Image.memory(base64Decode(datos), fit: BoxFit.contain, gaplessPlayback: true),
              ),
            ),
    );
  }
}

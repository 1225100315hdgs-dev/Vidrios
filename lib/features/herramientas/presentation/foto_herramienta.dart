import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/imagen.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/primary_button.dart';

/// Foto elegida para una herramienta, con su tamaño real en pixeles.
class FotoHerramienta {
  const FotoHerramienta(this.bytes, this.ancho, this.alto);
  final Uint8List bytes;
  final double ancho;
  final double alto;

  double get proporcion => ancho / alto;

  /// Abre la cámara o la galería. Null si la persona cancela o si la imagen
  /// no se puede leer (y se lo dice).
  static Future<FotoHerramienta?> elegir(BuildContext context, ImageSource origen) async {
    final x = await elegirImagen(context, origen, calidad: 88);
    if (x == null) return null;
    final bytes = await x.readAsBytes();
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final img = frame.image;
      final foto = FotoHerramienta(bytes, img.width.toDouble(), img.height.toDouble());
      img.dispose();
      codec.dispose();
      return foto;
    } catch (_) {
      if (context.mounted) Avisos.snack(context, 'No se pudo leer esa imagen. Prueba con otra.', error: true);
      return null;
    }
  }
}

/// Botones "Tomar foto" y "Galería" para el inicio de una herramienta.
class BotonesFoto extends StatelessWidget {
  const BotonesFoto({super.key, required this.alElegir});
  final ValueChanged<ImageSource> alElegir;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PrimaryButton(
        key: const Key('foto_camara'),
        onPressed: () => alElegir(ImageSource.camera),
        icono: Iconos.camara,
        texto: 'Tomar foto',
      ),
      const SizedBox(height: 10),
      SecondaryButton(
        key: const Key('foto_galeria'),
        onPressed: () => alElegir(ImageSource.gallery),
        icono: Iconos.galeria,
        texto: 'Elegir de la galería',
      ),
    ],
  );
}

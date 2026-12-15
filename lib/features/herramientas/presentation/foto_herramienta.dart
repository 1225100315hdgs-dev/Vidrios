import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

/// Foto elegida para una herramienta, con su tamaño real en pixeles.
class FotoHerramienta {
  const FotoHerramienta(this.bytes, this.ancho, this.alto);
  final Uint8List bytes;
  final double ancho;
  final double alto;

  double get proporcion => ancho / alto;

  /// Abre la cámara o la galería. Null si el usuario cancela o la imagen no
  /// se puede leer.
  static Future<FotoHerramienta?> elegir(ImageSource origen) async {
    final x = await ImagePicker()
        .pickImage(source: origen, maxWidth: 2048, imageQuality: 88);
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
      return null;
    }
  }
}

/// Botones "Tomar foto" y "Galería" para el inicio de una herramienta.
class BotonesFoto extends StatelessWidget {
  const BotonesFoto({super.key, required this.alElegir});
  final ValueChanged<ImageSource> alElegir;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: FilledButton.icon(
            key: const Key('foto_camara'),
            onPressed: () => alElegir(ImageSource.camera),
            icon: const Icon(Icons.photo_camera_rounded),
            label: const Text('Tomar foto'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('foto_galeria'),
            onPressed: () => alElegir(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_rounded),
            label: const Text('Galería'),
          ),
        ),
      ]);
}

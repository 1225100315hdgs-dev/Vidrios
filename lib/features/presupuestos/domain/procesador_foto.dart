import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Foto lista para guardar: completa y miniatura, ambas JPEG.
class FotoPreparada {
  const FotoPreparada(this.completa, this.miniatura);
  final Uint8List completa;
  final Uint8List miniatura;
}

/// Reduce y comprime fotos para que quepan en Firestore (plan gratuito):
/// un documento admite 1 MiB, así que la foto completa se deja en ≤ 450 KB
/// (≈ 600 KB en Base64) y la miniatura en ≤ 40 KB.
class ProcesadorFoto {
  ProcesadorFoto._();

  static const maxCompletaBytes = 450 * 1024;
  static const maxMiniaturaBytes = 40 * 1024;

  /// Pensada para correr con compute(): no toca Flutter.
  /// Devuelve null si los bytes no son una imagen válida.
  static FotoPreparada? preparar(Uint8List original) {
    final decodificada = img.decodeImage(original);
    if (decodificada == null) return null;
    final orientada = img.bakeOrientation(decodificada);
    return FotoPreparada(
      _ajustar(orientada, ladoMax: 1280, maxBytes: maxCompletaBytes),
      _ajustar(orientada, ladoMax: 360, maxBytes: maxMiniaturaBytes),
    );
  }

  static Uint8List _ajustar(img.Image foto, {required int ladoMax, required int maxBytes}) {
    var lado = ladoMax;
    while (true) {
      final reducida = (foto.width > lado || foto.height > lado)
          ? img.copyResize(
              foto,
              width: foto.width >= foto.height ? lado : null,
              height: foto.height > foto.width ? lado : null,
              interpolation: img.Interpolation.average,
            )
          : foto;
      for (final calidad in [80, 70, 60, 50, 40]) {
        final jpg = img.encodeJpg(reducida, quality: calidad);
        if (jpg.length <= maxBytes) return jpg;
      }
      if (lado <= 160) return img.encodeJpg(reducida, quality: 35);
      lado = (lado * 0.75).round();
    }
  }
}

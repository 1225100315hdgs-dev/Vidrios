import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/comunes.dart';

/// Abre la cámara o la galería. Devuelve null si la persona cancela; si el
/// teléfono no la puede abrir, se lo dice en vez de quedarse callado.
Future<XFile?> elegirImagen(BuildContext context, ImageSource origen, {double anchoMaximo = 2048, int? calidad}) async {
  try {
    return await ImagePicker().pickImage(source: origen, maxWidth: anchoMaximo, imageQuality: calidad);
  } on PlatformException catch (e) {
    // «already_active»: dos toques seguidos, ya se está abriendo.
    if (e.code != 'already_active' && context.mounted) {
      Avisos.snack(
        context,
        origen == ImageSource.camera
            ? 'No se pudo abrir la cámara. Prueba con la galería.'
            : 'No se pudo abrir la galería.',
        error: true,
      );
    }
    return null;
  }
}

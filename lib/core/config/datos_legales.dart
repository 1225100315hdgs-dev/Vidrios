/// Datos del responsable que aparecen en el Aviso de privacidad y en los
/// Términos (en la app y en las páginas de public/). Llénalos ANTES de subir
/// la app a AppGallery: si queda algún [COMPLETAR], la app muestra un aviso
/// de "plantilla" y la tienda la puede rechazar.
class DatosLegales {
  DatosLegales._();

  static const responsable = 'Hugo Daniel Godoy Solano';
  static const domicilio = 'México (teléfono de contacto: 418 126 5614)';
  static const correoContacto = '1225100315.hdgs@gmail.com';

  /// Dirección pública del aviso (Firebase Hosting), p. ej.
  /// https://tu-proyecto.web.app/privacidad.html
  static const urlPrivacidad = 'https://vidrio-presupuestos-hdgs.web.app/privacidad.html';

  static bool get completos => ![
        responsable,
        domicilio,
        correoContacto,
        urlPrivacidad,
      ].any((x) => x.contains('[COMPLETAR'));
}

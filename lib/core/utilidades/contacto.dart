import 'package:url_launcher/url_launcher.dart';

/// Acciones de contacto directo. Funcionan sin Google Play Services:
/// tel:, WhatsApp por enlace web y la dirección con el intent geo:, que
/// abre cualquier app de mapas instalada.
class Contacto {
  Contacto._();

  static Future<bool> llamar(String telefono) =>
      _abrir(Uri(scheme: 'tel', path: telefono));

  /// Teléfono mexicano de 10 dígitos -> +52.
  static Future<bool> whatsApp(String telefono, {String mensaje = ''}) {
    final digitos = telefono.replaceAll(RegExp(r'\D'), '');
    final internacional = digitos.length == 10 ? '52$digitos' : digitos;
    return _abrir(Uri.https('wa.me', '/$internacional',
        mensaje.isEmpty ? null : {'text': mensaje}));
  }

  /// Abre una página https (p. ej. la liga de pago) en el navegador.
  static Future<bool> web(String url) {
    final u = Uri.tryParse(url.trim());
    if (u == null || u.scheme != 'https') return Future.value(false);
    return _abrir(u);
  }

  static Future<bool> mapa(String direccion) =>
      _abrir(Uri(scheme: 'geo', path: '0,0', queryParameters: {'q': direccion}));

  static Future<bool> _abrir(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

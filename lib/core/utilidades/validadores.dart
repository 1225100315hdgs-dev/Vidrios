import 'dinero.dart';

/// Validadores de formularios. Devuelven null si el valor es válido o el
/// mensaje de error en español.
class Validadores {
  Validadores._();

  static final RegExp _correo = RegExp(r'^[\w.+\-]+@([\w\-]+\.)+[A-Za-z]{2,}$');

  static String? requerido(String? v, [String campo = 'Este campo']) =>
      (v == null || v.trim().isEmpty) ? '$campo es obligatorio' : null;

  static String? correo(String? v) {
    if (v == null || v.trim().isEmpty) return 'Escribe tu correo electrónico';
    return _correo.hasMatch(v.trim()) ? null : 'Correo electrónico no válido';
  }

  static String? correoOpcional(String? v) => (v == null || v.trim().isEmpty) ? null : correo(v);

  static String? contrasena(String? v) {
    if (v == null || v.isEmpty) return 'Escribe tu contraseña';
    if (v.length < 8) return 'Mínimo 8 caracteres';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Usa letras y números';
    }
    return null;
  }

  /// Teléfono mexicano: 10 dígitos (se ignoran espacios, guiones y la lada de
  /// país si se pegó de WhatsApp o de los contactos).
  static String? telefono(String? v) {
    if (v == null || v.trim().isEmpty) return 'El teléfono es obligatorio';
    final d = telefono10(v);
    return d.length == 10 ? null : 'El teléfono debe tener 10 dígitos';
  }

  static String soloDigitos(String v) => v.replaceAll(RegExp(r'\D'), '');

  /// Los 10 dígitos de un teléfono mexicano, aunque venga como «+52 418 123
  /// 4567», «+52 1 418…» o con el 044, 045 o 01 de antes.
  static String telefono10(String v) {
    final d = soloDigitos(v);
    for (final prefijo in const ['521', '044', '045', '52', '01']) {
      if (d.length == 10 + prefijo.length && d.startsWith(prefijo)) return d.substring(prefijo.length);
    }
    return d;
  }

  /// RFC opcional (persona física 13 o moral 12 caracteres).
  static String? rfcOpcional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final ok = RegExp(r'^[A-ZÑ&]{3,4}\d{6}[A-Z0-9]{3}$').hasMatch(v.trim().toUpperCase());
    return ok ? null : 'RFC no válido';
  }

  /// Medida en cm: mayor que cero y no mayor que [maximoCm].
  static String? medida(String? v, {required String campo, required double maximoCm}) {
    if (v == null || v.trim().isEmpty) return '$campo es obligatorio';
    final n = Numero.desdeTexto(v);
    if (n == null) return '$campo debe ser un número';
    if (n <= 0) return '$campo debe ser mayor que cero';
    // El vidrio se corta al milímetro: un decimal en cm (92.5) es lo exacto.
    if ((n * 10 - (n * 10).roundToDouble()).abs() > 1e-6) {
      return 'Usa máximo un decimal (92.5 cm = 925 mm)';
    }
    if (n > maximoCm) {
      return '$campo no puede pasar de ${Numero.corto(maximoCm)} cm';
    }
    return null;
  }

  static String? enteroPositivo(String? v, [String campo = 'La cantidad']) {
    if (v == null || v.trim().isEmpty) return '$campo es obligatoria';
    final n = int.tryParse(v.trim());
    if (n == null) return '$campo debe ser un número entero';
    if (n < 1) return '$campo debe ser 1 o más';
    return null;
  }

  static String? enteroNoNegativo(String? v, [String campo = 'El valor']) {
    if (v == null || v.trim().isEmpty) return null;
    final n = int.tryParse(v.trim());
    if (n == null || n < 0) return '$campo debe ser un entero de 0 o más';
    return null;
  }

  static String? dinero(String? v, [String campo = 'El importe']) {
    if (v == null || v.trim().isEmpty) return '$campo es obligatorio';
    final c = Dinero.desdeTexto(v);
    if (c == null) return '$campo no es válido (máximo 2 decimales)';
    if (c < 0) return '$campo no puede ser negativo';
    return null;
  }

  static String? porcentaje(String? v, {double maximo = 100}) {
    if (v == null || v.trim().isEmpty) return 'Escribe un porcentaje';
    final n = Numero.desdeTexto(v);
    if (n == null) return 'Debe ser un número';
    if (n < 0) return 'No puede ser negativo';
    if (n > maximo) return 'Máximo ${Numero.corto(maximo)}%';
    return null;
  }

  /// Un número entre [minimo] y [maximo], con su unidad en el mensaje.
  static String? numeroEntre(String? v, double minimo, double maximo, {String unidad = ''}) {
    final n = Numero.desdeTexto(v ?? '');
    final u = unidad.isEmpty ? '' : ' $unidad';
    if (n == null) return 'Escribe un número';
    if (n < minimo) return minimo == 0 ? 'No puede ser negativo' : 'Mínimo ${Numero.corto(minimo)}$u';
    if (n > maximo) return 'Máximo ${Numero.corto(maximo)}$u';
    return null;
  }

  /// Normaliza para búsquedas: minúsculas y sin acentos.
  static String normalizar(String s) {
    const con = 'áéíóúüñ';
    const sin = 'aeiouun';
    var r = s.trim().toLowerCase();
    for (var i = 0; i < con.length; i++) {
      r = r.replaceAll(con[i], sin[i]);
    }
    return r;
  }
}

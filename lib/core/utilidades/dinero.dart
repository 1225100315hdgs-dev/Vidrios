import 'package:intl/intl.dart';

/// Monedas disponibles en Ajustes. Los importes siempre se guardan en
/// centavos; la moneda solo cambia cómo se muestran y el importe con letra.
enum Moneda {
  mxn('MXN', r'$', 'PESO', 'PESOS', 'M.N.', 'Peso mexicano'),
  usd('USD', r'US$', 'DÓLAR', 'DÓLARES', 'USD', 'Dólar estadounidense');

  const Moneda(this.codigo, this.simbolo, this.singular, this.plural, this.sufijo, this.nombre);

  final String codigo;
  final String simbolo;
  final String singular;
  final String plural;
  final String sufijo;
  final String nombre;

  static Moneda desdeCodigo(String? c) => Moneda.values.firstWhere((m) => m.codigo == c, orElse: () => Moneda.mxn);
}

/// Todo el dinero de la app se maneja en CENTAVOS (int), nunca en double.
/// Solo se convierte a pesos con decimales al mostrarlo.
class Dinero {
  Dinero._();

  static Moneda _actual = Moneda.mxn;
  static NumberFormat _formato = _crear(Moneda.mxn);

  static NumberFormat _crear(Moneda m) => NumberFormat.currency(locale: 'es_MX', symbol: m.simbolo, decimalDigits: 2);

  /// Moneda con la que se muestran los importes (la fija la configuración
  /// del negocio al cargar; ver app.dart).
  static Moneda get moneda => _actual;
  static set moneda(Moneda m) {
    if (m == _actual) return;
    _actual = m;
    _formato = _crear(m);
  }

  /// 144803 -> "$1,448.03"
  static String formatear(int centavos) => _formato.format(centavos / 100);

  /// 144803 -> "1448.03" (para campos de texto y CSV).
  static String aTextoPlano(int centavos) {
    final signo = centavos < 0 ? '-' : '';
    final abs = centavos.abs();
    return '$signo${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}';
  }

  /// Redondea "medio hacia arriba" a centavo entero un importe calculado.
  /// Tolera errores binarios (p. ej. 199.72999999 -> 19973 si debía ser .5).
  static int redondear(double centavos) {
    if (centavos >= 0) return (centavos + 1e-7).round();
    return -((-centavos) + 1e-7).round();
  }

  /// Convierte lo que el usuario escribe ("1,250", "1,250.50", "1250,5",
  /// "$300") a centavos. Devuelve null si no es un número válido o tiene más
  /// de dos decimales.
  static int? desdeTexto(String? texto) {
    if (texto == null) return null;
    final t = Numero.sinComas(texto.replaceAll(' ', '').replaceAll(r'$', ''));
    if (t.isEmpty) return null;
    final m = RegExp(r'^(-?)(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
    if (m == null) return null;
    final enteros = int.parse(m.group(2)!);
    final dec = (m.group(3) ?? '').padRight(2, '0');
    final valor = enteros * 100 + (dec.isEmpty ? 0 : int.parse(dec));
    return m.group(1) == '-' ? -valor : valor;
  }
}

/// Números decimales que NO son dinero (medidas, porcentajes, áreas).
class Numero {
  Numero._();

  static final RegExp _miles = RegExp(r'^-?[1-9]\d{0,2}(,\d{3})+(\.\d+)?$');

  /// ¿Las comas separan miles, como se escribe en México? "1,250" y
  /// "12,500.50" sí; "1,5", "92,5" y "0,500" no (ahí la coma es el punto
  /// decimal).
  static bool conMiles(String t) => _miles.hasMatch(t);

  /// Deja el número con punto decimal y sin separador de miles:
  /// "1,250" -> "1250", "1,250.5" -> "1250.5", "1,5" -> "1.5".
  static String sinComas(String texto) {
    final t = texto.trim();
    final quitar = conMiles(t) || (t.contains(',') && t.contains('.'));
    return t.replaceAll(',', quitar ? '' : '.');
  }

  static double? desdeTexto(String? texto) {
    if (texto == null) return null;
    final t = sinComas(texto.replaceAll(' ', '').replaceAll('%', ''));
    final n = t.isEmpty ? null : double.tryParse(t);
    // "Infinity" y "NaN" también los lee Dart, pero no son un número escrito.
    return n != null && n.isFinite ? n : null;
  }

  static final NumberFormat _corto = NumberFormat('#,##0.##', 'es_MX');
  static final NumberFormat _area = NumberFormat('#,##0.00', 'es_MX');
  static final NumberFormat _medida = NumberFormat('#,##0.0', 'es_MX');

  static String corto(num v) => _corto.format(v);

  /// Área siempre con 2 decimales: «4.13 m²», «1.20 m²».
  static String area(num v) => '${_area.format(v)} m²';

  /// Medida en cm siempre con 1 decimal (el milímetro): «74.0», «92.5».
  static String medida(num v) => _medida.format(v);

  /// Muestra un número sin ".0" para rellenar campos de texto.
  static String paraCampo(num? v) {
    if (v == null) return '';
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toString();
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// Formatos de fecha en español de México y conversión desde Firestore.
class Fechas {
  Fechas._();

  static final DateFormat _corta = DateFormat('dd/MM/yyyy', 'es_MX');
  static final DateFormat _conHora = DateFormat('dd/MM/yyyy HH:mm', 'es_MX');
  static final DateFormat _larga = DateFormat("d 'de' MMMM 'de' yyyy", 'es_MX');

  static String corta(DateTime d) => _corta.format(d);
  static String conHora(DateTime d) => _conHora.format(d);
  static String larga(DateTime d) => _larga.format(d);

  /// "Hoy", "Ayer", "12 dic" o, si es de otro año, "12 dic 2025".
  static String cercana(DateTime d, [DateTime? ahora]) {
    final hoy = ahora ?? DateTime.now();
    final dias = DateTime.utc(hoy.year, hoy.month, hoy.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays;
    if (dias == 0) return 'Hoy';
    if (dias == 1) return 'Ayer';
    if (dias == -1) return 'Mañana';
    final mes = DateFormat('MMM', 'es_MX').format(d).replaceAll('.', '');
    return d.year == hoy.year ? '${d.day} $mes' : '${d.day} $mes ${d.year}';
  }

  static DateTime? leer(Object? v) {
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    if (v is String) return DateTime.tryParse(v);
    if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
    return null;
  }

  static DateTime leerOAhora(Object? v) => leer(v) ?? DateTime.now();

  static Timestamp? aTimestamp(DateTime? d) => d == null ? null : Timestamp.fromDate(d);

  /// Último instante del día [dias] después de [desde].
  static DateTime finDelDiaMas(DateTime desde, int dias) =>
      DateTime(desde.year, desde.month, desde.day + dias, 23, 59, 59);
}

/// Lectura tolerante de mapas de Firestore.
class Leer {
  Leer._();

  static String texto(Object? v, [String porDefecto = '']) => v is String ? v : (v == null ? porDefecto : v.toString());

  static String? textoONulo(Object? v) => (v is String && v.trim().isNotEmpty) ? v : null;

  static int entero(Object? v, [int porDefecto = 0]) => v is num ? v.toInt() : (int.tryParse('$v') ?? porDefecto);

  static double decimal(Object? v, [double porDefecto = 0]) =>
      v is num ? v.toDouble() : (double.tryParse('$v') ?? porDefecto);

  static bool booleano(Object? v, [bool porDefecto = false]) => v is bool ? v : porDefecto;

  static Map<String, dynamic> mapa(Object? v) =>
      v is Map<Object?, Object?> ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  static List<Map<String, dynamic>> listaMapas(Object? v) => v is List<Object?>
      ? v.whereType<Map<Object?, Object?>>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];
}

import 'dart:convert';
import 'dart:typed_data';

/// CSV compatible con Excel en español (separador coma, UTF-8 con BOM para
/// que Excel muestre bien los acentos).
class Csv {
  Csv._();

  static String _celda(Object? v) {
    final s = v?.toString() ?? '';
    if (s.contains(RegExp(r'[",\n\r]'))) return '"${s.replaceAll('"', '""')}"';
    return s;
  }

  static String texto(List<String> encabezados, List<List<Object?>> filas) {
    final b = StringBuffer()..writeln(encabezados.map(_celda).join(','));
    for (final f in filas) {
      b.writeln(f.map(_celda).join(','));
    }
    return b.toString();
  }

  static Uint8List bytes(List<String> encabezados, List<List<Object?>> filas) =>
      Uint8List.fromList(
          [0xEF, 0xBB, 0xBF, ...utf8.encode(texto(encabezados, filas))]);
}

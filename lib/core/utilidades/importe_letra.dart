import 'dinero.dart';

/// Importe con letra para el PDF, al estilo de facturas mexicanas:
/// 144803 centavos -> "MIL CUATROCIENTOS CUARENTA Y OCHO PESOS 03/100 M.N."
class ImporteLetra {
  ImporteLetra._();

  static const _unidades = [
    '',
    'UNO',
    'DOS',
    'TRES',
    'CUATRO',
    'CINCO',
    'SEIS',
    'SIETE',
    'OCHO',
    'NUEVE',
    'DIEZ',
    'ONCE',
    'DOCE',
    'TRECE',
    'CATORCE',
    'QUINCE',
    'DIECISÉIS',
    'DIECISIETE',
    'DIECIOCHO',
    'DIECINUEVE',
    'VEINTE',
    'VEINTIUNO',
    'VEINTIDÓS',
    'VEINTITRÉS',
    'VEINTICUATRO',
    'VEINTICINCO',
    'VEINTISÉIS',
    'VEINTISIETE',
    'VEINTIOCHO',
    'VEINTINUEVE',
  ];
  static const _decenas = ['', '', '', 'TREINTA', 'CUARENTA', 'CINCUENTA', 'SESENTA', 'SETENTA', 'OCHENTA', 'NOVENTA'];
  static const _centenas = [
    '',
    'CIENTO',
    'DOSCIENTOS',
    'TRESCIENTOS',
    'CUATROCIENTOS',
    'QUINIENTOS',
    'SEISCIENTOS',
    'SETECIENTOS',
    'OCHOCIENTOS',
    'NOVECIENTOS',
  ];

  static String desdeCentavos(int centavos, {Moneda? moneda}) {
    final m = moneda ?? Dinero.moneda;
    if (centavos < 0) throw ArgumentError('El importe no puede ser negativo');
    final pesos = centavos ~/ 100;
    final cent = (centavos % 100).toString().padLeft(2, '0');
    final letras = pesos == 0 ? 'CERO' : numeroALetras(pesos);
    // "UN MILLÓN DE PESOS" lleva "DE" cuando termina en millones exactos.
    final de = (pesos >= 1000000 && pesos % 1000000 == 0) ? ' DE' : '';
    final nombre = pesos == 1 ? m.singular : m.plural;
    return '$letras$de $nombre $cent/100 ${m.sufijo}';
  }

  /// Convierte un entero (0 a 999,999,999,999) a letras en mayúsculas.
  static String numeroALetras(int n) {
    if (n < 0 || n > 999999999999) {
      throw ArgumentError('Fuera de rango: $n');
    }
    if (n == 0) return 'CERO';
    final partes = <String>[];
    final millones = n ~/ 1000000;
    final miles = (n % 1000000) ~/ 1000;
    final resto = n % 1000;

    if (millones > 0) {
      partes.add(millones == 1 ? 'UN MILLÓN' : '${_apocopar(_hasta999999(millones))} MILLONES');
    }
    if (miles > 0) {
      partes.add(miles == 1 ? 'MIL' : '${_apocopar(_hasta999(miles))} MIL');
    }
    if (resto > 0) partes.add(_apocopar(_hasta999(resto)));
    return partes.join(' ');
  }

  static String _hasta999999(int n) {
    final miles = n ~/ 1000;
    final resto = n % 1000;
    final p = <String>[];
    if (miles > 0) {
      p.add(miles == 1 ? 'MIL' : '${_apocopar(_hasta999(miles))} MIL');
    }
    if (resto > 0) p.add(_hasta999(resto));
    return p.join(' ');
  }

  static String _hasta999(int n) {
    if (n == 100) return 'CIEN';
    final c = n ~/ 100;
    final r = n % 100;
    final p = <String>[];
    if (c > 0) p.add(_centenas[c]);
    if (r > 0) {
      if (r < 30) {
        p.add(_unidades[r]);
      } else {
        final d = r ~/ 10;
        final u = r % 10;
        p.add(u == 0 ? _decenas[d] : '${_decenas[d]} Y ${_unidades[u]}');
      }
    }
    return p.join(' ');
  }

  /// Delante de "MIL", "MILLONES" y "PESOS" se usa "UN"/"VEINTIÚN"
  /// (apócope): "VEINTIÚN MIL", "UN MIL" -> se maneja aparte.
  static String _apocopar(String s) {
    if (s.endsWith('VEINTIUNO')) {
      return '${s.substring(0, s.length - 'VEINTIUNO'.length)}VEINTIÚN';
    }
    if (s.endsWith('UNO')) return '${s.substring(0, s.length - 3)}UN';
    return s;
  }
}

import 'dart:convert';

import '../../../core/utilidades/validadores.dart';
import '../../catalogo/domain/catalogo.dart';
import 'ia.dart';

/// Lo que Vidrín entendió de una cotización dictada.
class CotizacionVoz {
  const CotizacionVoz({
    this.transcripcion = '',
    this.cliente = '',
    this.telefono = '',
    this.material = '',
    this.instalacion = false,
    this.medidas = const [],
  });

  final String transcripcion;
  final String cliente;

  /// Solo dígitos (10 en México) o vacío.
  final String telefono;

  /// Vidrio como se dijo ("claro de seis").
  final String material;
  final bool instalacion;
  final List<MedidaLeida> medidas;

  bool get vacia => medidas.isEmpty && cliente.isEmpty;

  /// Lee la respuesta JSON de Gemini. Lo que no venga se queda vacío.
  static CotizacionVoz desdeRespuesta(String respuesta) {
    Object? datos;
    try {
      datos = jsonDecode(RespuestasIA.limpiarJson(respuesta));
    } catch (_) {
      return const CotizacionVoz();
    }
    if (datos is! Map) return const CotizacionVoz();
    final mapa = datos;
    String texto(String clave) => mapa[clave] is String ? (mapa[clave] as String).trim() : '';
    final digitos = texto('telefono').replaceAll(RegExp(r'\D'), '');
    return CotizacionVoz(
      transcripcion: texto('transcripcion'),
      cliente: texto('cliente'),
      telefono: digitos.length >= 10 ? digitos.substring(digitos.length - 10) : '',
      material: texto('material'),
      instalacion: mapa['instalacion'] == true,
      medidas: RespuestasIA.medidas(respuesta),
    );
  }

  /// El vidrio del catálogo que mejor coincide con lo que se dijo
  /// ("claro de seis" → "Claro 6 mm"). null si nada se parece.
  static MaterialCatalogo? buscarMaterial(String dicho, List<MaterialCatalogo> vidrios) {
    final palabras = _palabras(dicho);
    if (palabras.isEmpty) return null;
    MaterialCatalogo? mejor;
    var puntos = 0;
    for (final m in vidrios) {
      final delMaterial = {
        ..._palabras('${m.nombre} ${m.tipoVidrio} ${m.categoria}'),
        if (m.grosorMm > 0) _numero(m.grosorMm),
      };
      var p = 0;
      for (final w in palabras) {
        if (delMaterial.contains(w)) p += RegExp(r'^\d').hasMatch(w) ? 1 : 2;
      }
      if (p > puntos) {
        puntos = p;
        mejor = m;
      }
    }
    // Basta con que coincida el tipo (una palabra) para elegirlo.
    return puntos >= 2 ? mejor : null;
  }

  static const _numeros = {
    'tres': '3',
    'cuatro': '4',
    'cinco': '5',
    'seis': '6',
    'ocho': '8',
    'diez': '10',
    'doce': '12',
    'dos': '2',
    'uno': '1',
  };
  static const _ignorar = {'de', 'del', 'la', 'el', 'mm', 'milimetros', 'vidrio', 'cristal', 'con', 'y'};

  static String _numero(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : '$v';

  static Set<String> _palabras(String texto) => {
    for (final w in Validadores.normalizar(texto).split(RegExp(r'[^a-z0-9.]+')))
      if (w.isNotEmpty && !_ignorar.contains(w)) _numeros[w] ?? w.replaceAll(RegExp(r'mm$'), ''),
  }..remove('');
}

class PromptsVoz {
  PromptsVoz._();

  static const cotizar = '''
Eres Vidrín, asistente de una vidriería en México. En el audio, el vidriero
dicta una cotización en español de México. Devuelve SOLO JSON con:
- "transcripcion": lo que dijo, tal cual, en una línea.
- "cliente": nombre del cliente si lo dice ("para Laura Méndez" → "Laura Méndez"), si no "".
- "telefono": si dicta un teléfono, solo los dígitos; si no "".
- "material": el vidrio como lo dijo ("claro de seis", "templado 10 mm", "espejo"), si no "".
- "instalacion": true si pide instalación o colocación.
- "medidas": lista de piezas con "ancho", "alto", "piezas" y "unidad".
Reglas de medidas:
- La primera cifra es el ancho y la segunda el alto ("uno veinte por uno cincuenta").
- "uno veinte" o "1.20" son metros → ancho 1.2, unidad "m". "ochenta centímetros" → 80, "cm".
  Si dice números sin unidad mayores a 10 ("ochenta por sesenta"), son cm.
- "tres ventanas de…" → piezas 3. Si no dice cuántas, 1.
- Si una medida no se entiende bien, ponla y marca "dudosa": true.
No inventes nada que no se haya dicho.
''';

  /// Foto de la hoja de medidas: además de las medidas, el cliente, su
  /// teléfono y el vidrio si vienen escritos. Así la cotización se arma sola.
  static const cotizarFoto = '''
Eres Vidrín, asistente de una vidriería en México. En la imagen hay una hoja,
nota, dibujo o pizarrón donde un cliente anotó medidas de vidrios, ventanas,
canceles o espejos. Devuelve SOLO JSON con:
- "transcripcion": en una línea, lo que dice la hoja (resumido).
- "cliente": nombre del cliente si está escrito, si no "".
- "telefono": teléfono escrito, solo los dígitos; si no "".
- "material": el vidrio si se indica ("claro 6 mm", "templado", "espejo"), si no "".
- "instalacion": true si pide instalación o colocación.
- "medidas": TODAS las medidas en el orden en que aparecen, con "ancho", "alto",
  "piezas", "unidad" y "nota" (a qué corresponde: baño, recámara…).
Reglas de medidas:
- Números tal como están escritos; fracciones como 47 1/2 → 47.5.
  Si solo dice "120 x 90", el primero es el ancho.
- "unidad": cm, mm, m o in (pulgadas, comillas "). Si no se indica, deduce por el
  tamaño: de 10 a 400 suelen ser cm; mayores de 400, mm; menores de 4 con decimales, m.
- "piezas": cuántas iguales (por defecto 1).
- Si una medida no se lee con claridad, ponla y marca "dudosa": true.
No inventes medidas ni datos que no estén escritos.
''';
}

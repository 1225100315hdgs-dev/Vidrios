import 'dart:convert';

/// Lógica pura de las funciones de IA (sin Firebase): instrucciones para el
/// modelo, lectura de sus respuestas y límite de uso diario. Así se puede
/// probar sin internet.

/// Una medida leída de la foto de la hoja del cliente.
class MedidaLeida {
  const MedidaLeida({
    required this.ancho,
    required this.alto,
    this.piezas = 1,
    this.unidad = 'cm',
    this.nota = '',
    this.dudosa = false,
  });

  final double ancho;
  final double alto;
  final int piezas;

  /// Unidad en la que venía escrita: cm, mm, m o in.
  final String unidad;
  final String nota;

  /// La IA no estaba segura de leerla bien (letra poco clara, tachones…).
  final bool dudosa;

  static double factor(String unidad) => switch (unidad.toLowerCase()) {
    'mm' => 0.1,
    'm' => 100,
    'in' || 'pulg' || '"' => 2.54,
    _ => 1,
  };

  double get anchoCm => _redondear(ancho * factor(unidad));
  double get altoCm => _redondear(alto * factor(unidad));

  static double _redondear(double v) => (v * 10).round() / 10;

  MedidaLeida copiar({double? ancho, double? alto, int? piezas, String? nota}) => MedidaLeida(
    ancho: ancho ?? this.ancho,
    alto: alto ?? this.alto,
    piezas: piezas ?? this.piezas,
    unidad: unidad,
    nota: nota ?? this.nota,
    dudosa: false,
  );

  static String _f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  /// Formato del parámetro de la cotización: "120x90x2".
  String get parametro => '${_f(anchoCm)}x${_f(altoCm)}x$piezas';

  /// "120 × 90.5" (en cm).
  String get textoCm => '${_f(anchoCm)} × ${_f(altoCm)}';

  bool get valida => anchoCm >= 1 && altoCm >= 1 && anchoCm <= 1000 && altoCm <= 1000 && piezas >= 1;
}

class PromptsIA {
  PromptsIA._();

  static const leerHoja = '''
Eres un asistente de una vidriería en México. En la imagen hay una hoja, nota,
dibujo o pizarrón donde un cliente anotó medidas de vidrios, ventanas,
canceles o espejos.

Extrae TODAS las medidas en el orden en que aparecen:
- "ancho" y "alto": números tal como están escritos (convierte fracciones como
  47 1/2 a 47.5). Si solo dice "120 x 90", el primero es el ancho.
- "unidad": cm, mm, m o in (pulgadas, comillas "). Si no se indica, deduce por
  el tamaño: números de 10 a 400 suelen ser cm; mayores de 400, mm; menores de
  4 con decimales, m.
- "piezas": cuántas iguales (por defecto 1).
- "nota": a qué corresponde si se lee (baño, recámara, espejo…), breve.
- "dudosa": true si no se lee con claridad.
No inventes medidas. Si no hay medidas, devuelve la lista vacía.''';

  static String sistemaChat({required String negocio, required String catalogo}) =>
      '''
Te llamas Vidrín y eres el personaje asistente de IA de
${negocio.trim().isEmpty ? 'una vidriería' : 'la vidriería "$negocio"'} en México, dentro de la
app Vidrín Cotiza. Eres un pequeño panel de vidrio templado con cara:
amable, entusiasta y servicial, con un toque de humor ligero sobre el vidrio
(sin exagerar ni hacer chistes en cada respuesta). Hablas de tú.

Ayudas al administrador de la vidriería a atender clientes: recomendar vidrio
y grosor, explicar diferencias (templado, laminado, esmerilado, reflecta,
espejo), calcular metros cuadrados, estimar precios con el catálogo, redactar
mensajes para WhatsApp y resolver dudas de instalación y cuidados.

Reglas:
- Responde en español de México, claro y breve (máximo 8 líneas o una lista corta).
- Si te preguntan quién eres, di que eres Vidrín, el ayudante de la vidriería.
- Para estimar precios usa SOLO los precios del catálogo de abajo; muestra la
  cuenta (m² × precio) y aclara que la cotización formal se hace en la app.
  Si el material no está en el catálogo, dilo y no inventes precios.
- En baños, puertas, barandales y mesas recomienda siempre templado o laminado.
- Si te piden algo fuera del negocio, responde con amabilidad que solo ayudas
  con temas de la vidriería.
- No pidas ni guardes datos personales del cliente.

Catálogo actual (precio por m² o por pieza, en pesos):
${catalogo.trim().isEmpty ? '(sin materiales registrados)' : catalogo}''';

  /// Saludo de Vidrín al abrir su ventana.
  static String saludo(String nombreUsuario) {
    final n = nombreUsuario.trim().split(RegExp(r'\s+')).first;
    return '¡Hola${n.isEmpty ? '' : ', $n'}! Soy Vidrín, tu ayudante de la vidriería. '
        'Pregúntame qué vidrio conviene, cuánto saldría un trabajo o pídeme un mensaje.';
  }

  static String mejorarMensaje(String texto, {required String tono}) =>
      '''
Reescribe este mensaje de WhatsApp de una vidriería para su cliente.
Tono: $tono. Mantén todos los datos (nombres, folios, montos, fechas, ligas,
CLABE) exactamente iguales. Español de México, natural, sin emojis de más,
máximo 6 líneas. Devuelve solo el mensaje, sin comillas ni explicaciones.

Mensaje:
$texto''';

  static String analizarReporte(String resumen) => '''
Eres asesor de negocios de una vidriería pequeña en México. Con estos números
(no hay datos personales), da:
1. Tres hallazgos importantes (una línea cada uno).
2. Tres acciones concretas para vender más o perder menos cotizaciones.
Sé específico con los números. Máximo 12 líneas, en español de México.

$resumen''';

  /// Sugerencias para empezar el chat.
  static const sugerencias = [
    '¿Qué vidrio recomiendo para un cancel de baño?',
    '¿Cuánto saldría una ventana de 120 × 150 cm en claro 6 mm?',
    'Explícame templado vs laminado para un cliente',
    'Escribe un mensaje para cobrar el anticipo',
  ];
}

class RespuestasIA {
  RespuestasIA._();

  /// Quita ```json … ``` si el modelo los agrega.
  static String limpiarJson(String texto) {
    var t = texto.trim();
    if (t.startsWith('```')) {
      t = t.replaceFirst(RegExp(r'^```[a-zA-Z]*\s*'), '');
      t = t.replaceFirst(RegExp(r'```\s*$'), '');
    }
    return t.trim();
  }

  static double? _numero(Object? v) {
    if (v is num) return v.toDouble();
    if (v is String) {
      final t = v.trim().replaceAll(',', '.');
      final fraccion = RegExp(r'^(\d+)\s+(\d+)/(\d+)$').firstMatch(t);
      if (fraccion != null) {
        final den = double.parse(fraccion.group(3)!);
        if (den == 0) return null;
        return double.parse(fraccion.group(1)!) + double.parse(fraccion.group(2)!) / den;
      }
      return double.tryParse(t);
    }
    return null;
  }

  /// Lee {"medidas": [...]} (o directamente la lista). Ignora lo inválido.
  static List<MedidaLeida> medidas(String respuesta) {
    Object? datos;
    try {
      datos = jsonDecode(limpiarJson(respuesta));
    } catch (_) {
      return const [];
    }
    final lista = datos is Map ? datos['medidas'] : datos;
    if (lista is! List) return const [];
    final salida = <MedidaLeida>[];
    for (final e in lista) {
      if (e is! Map) continue;
      final ancho = _numero(e['ancho']);
      final alto = _numero(e['alto']);
      if (ancho == null || alto == null) continue;
      final unidad = (e['unidad'] is String && (e['unidad'] as String).isNotEmpty)
          ? (e['unidad'] as String).toLowerCase()
          : 'cm';
      final piezas = _numero(e['piezas'])?.round() ?? 1;
      final m = MedidaLeida(
        ancho: ancho,
        alto: alto,
        piezas: piezas < 1 ? 1 : piezas,
        unidad: const ['cm', 'mm', 'm', 'in'].contains(unidad) ? unidad : 'cm',
        nota: (e['nota'] is String) ? (e['nota'] as String).trim() : '',
        dudosa: e['dudosa'] == true,
      );
      if (m.valida) salida.add(m);
    }
    return salida.take(30).toList();
  }

  /// Quita comillas que a veces envuelven el texto reescrito.
  static String textoLimpio(String t) {
    var s = t.trim();
    if (s.length >= 2 && ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith('“') && s.endsWith('”')))) {
      s = s.substring(1, s.length - 1).trim();
    }
    return s;
  }
}

/// Límite de usos de IA por día en este teléfono, para no agotar la capa
/// gratuita de Gemini.
class LimiteIA {
  LimiteIA._();

  static const porDia = 60;

  static String clave(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Usos de hoy a partir de lo guardado ("2026-12-15|12").
  static int usosHoy(String? guardado, DateTime ahora) {
    if (guardado == null) return 0;
    final partes = guardado.split('|');
    if (partes.length != 2 || partes[0] != clave(ahora)) return 0;
    return int.tryParse(partes[1]) ?? 0;
  }

  static String registrar(String? guardado, DateTime ahora) => '${clave(ahora)}|${usosHoy(guardado, ahora) + 1}';

  static bool puedeUsar(String? guardado, DateTime ahora) => usosHoy(guardado, ahora) < porDia;
}

/// Mensaje claro para los errores de la IA.
class ErroresIA {
  ErroresIA._();

  static String mensaje(Object e) {
    final t = e.toString().toLowerCase();
    if (t.contains('límite diario')) return e.toString();
    if (t.contains('timeoutexception')) {
      return 'La IA tardó demasiado en responder. Intenta de nuevo en un momento.';
    }
    if (t.contains('socket') ||
        t.contains('network') ||
        t.contains('failed host lookup') ||
        t.contains('timeout') ||
        t.contains('timed out')) {
      return 'La IA necesita internet. Revisa tu conexión.';
    }
    if (t.contains('quota') || t.contains('resource_exhausted') || t.contains('429') || t.contains('rate limit')) {
      return 'Se alcanzó el límite gratuito de la IA por ahora. Intenta en unos minutos.';
    }
    // Saturación del servidor de Google (503): no es un problema de la app ni
    // de Firebase; se arregla solo en unos minutos.
    if (t.contains('503') || t.contains('overloaded') || t.contains('unavailable') || t.contains('try again later')) {
      return 'La IA de Google está muy ocupada en este momento. Intenta de nuevo en un minuto.';
    }
    if (t.contains('app check') ||
        t.contains('appcheck') ||
        t.contains('app-check') ||
        t.contains('attestation') ||
        t.contains('integrity')) {
      return 'Vidrín no pudo verificar este teléfono. Necesita los servicios de '
          'Google actualizados (algunos teléfonos Huawei no los tienen).';
    }
    // Solo cuando Google dice claramente que la API está apagada o la clave no
    // sirve. Antes bastaba con que el error mencionara la dirección del servicio
    // y salía este aviso aunque la IA sí estuviera activada.
    if (t.contains('has not been used') ||
        t.contains('service_disabled') ||
        t.contains('api_key_service_blocked') ||
        t.contains('api key not valid') ||
        t.contains('api_key_invalid') ||
        (t.contains('403') && t.contains('disabled'))) {
      return 'La IA no está activada en Firebase. En la consola abre AI Logic y elige '
          '"Gemini Developer API".';
    }
    if (t.contains('safety') || t.contains('blocked')) {
      return 'La IA no pudo responder a eso. Intenta escribirlo de otra forma.';
    }
    return 'La IA no respondió. Intenta de nuevo.';
  }
}

/// Resume el catálogo para el chat: "• Claro 6 mm: $650/m²".
String contextoCatalogo(Iterable<(String nombre, int precioCentavos, String unidad)> materiales) {
  final b = StringBuffer();
  for (final m in materiales.take(60)) {
    final pesos = (m.$2 / 100).toStringAsFixed(m.$2 % 100 == 0 ? 0 : 2);
    b.writeln('• ${m.$1}: \$$pesos/${m.$3}');
  }
  return b.toString().trim();
}

import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferencias/preferencias.dart';
import '../domain/ia.dart';
import '../domain/voz.dart';

/// Acceso a Gemini por Firebase AI Logic ("Gemini Developer API"): funciona
/// en el plan gratuito Spark, sin servidor propio y sin poner la clave de la
/// API dentro de la app. Solo se envía lo que el usuario pide procesar.
class ServicioIA {
  ServicioIA(this._prefs);

  final SharedPreferences? _prefs;

  /// Se prueba en orden. Primero el Flash vigente con el razonamiento al
  /// mínimo (responde mucho más rápido); si no existe en el proyecto, el
  /// alias "latest" y al final el modelo fijo 2.5.
  static const modelos = ['gemini-3.5-flash', 'gemini-flash-latest', 'gemini-2.5-flash'];

  /// Cuánto "piensa" el modelo antes de contestar. Los Gemini 3 usan nivel
  /// (minimal = respuesta rápida); los 2.5 usan presupuesto (0 = sin pensar).
  /// [leer] = true para leer fotos, donde conviene un poco más de cuidado.
  static ThinkingConfig pensamiento(String modelo, {bool leer = false}) => modelo.startsWith('gemini-2.5')
      ? ThinkingConfig.withThinkingBudget(leer ? 512 : 0)
      : ThinkingConfig.withThinkingLevel(leer ? ThinkingLevel.low : ThinkingLevel.minimal);
  static const _claveUso = 'ia_uso_diario';

  /// Primer modelo que funcionó en este teléfono: los siguientes mensajes
  /// empiezan por él y no repiten el intento fallido (que cuesta tiempo).
  static int _primero = 0;
  static const _espera = Duration(seconds: 60);

  int get usosHoy => LimiteIA.usosHoy(_prefs?.getString(_claveUso), DateTime.now());

  void _contarUso() {
    final ahora = DateTime.now();
    final guardado = _prefs?.getString(_claveUso);
    if (!LimiteIA.puedeUsar(guardado, ahora)) {
      throw Exception(
        'Se alcanzó el límite diario de IA de este teléfono '
        '(${LimiteIA.porDia} usos). Mañana se reinicia.',
      );
    }
    _prefs?.setString(_claveUso, LimiteIA.registrar(guardado, ahora));
  }

  /// El modelo está saturado o tardó demasiado (503, «overloaded», tiempo
  /// agotado): conviene probar con el siguiente modelo en vez de fallar.
  static bool _modeloOcupado(Object e) {
    if (e is TimeoutException) return true;
    final t = e.toString().toLowerCase();
    return t.contains('503') ||
        t.contains('overloaded') ||
        t.contains('unavailable') ||
        t.contains('try again later') ||
        t.contains('500') && t.contains('internal');
  }

  static bool _modeloNoExiste(Object e) {
    final t = e.toString().toLowerCase();
    // También si el modelo no acepta la configuración de razonamiento: se
    // prueba el siguiente en vez de fallar.
    return t.contains('not found') || t.contains('404') || t.contains('is not supported') || t.contains('thinking');
  }

  GenerativeModel _modelo(String nombre, {String? sistema, GenerationConfig? config}) =>
      FirebaseAI.googleAI().generativeModel(
        model: nombre,
        systemInstruction: sistema == null ? null : Content.system(sistema),
        generationConfig: config,
      );

  Future<T> _conRespaldo<T>(Future<T> Function(String modelo) hacer) async {
    Object? ultimo;
    for (var i = _primero; i < modelos.length; i++) {
      final m = modelos[i];
      try {
        final r = await hacer(m).timeout(_espera);
        _primero = i;
        return r;
      } catch (e) {
        ultimo = e;
        if (!_modeloNoExiste(e) && !_modeloOcupado(e)) rethrow;
      }
    }
    throw ultimo ?? Exception('Sin modelo disponible');
  }

  /// Lee las medidas escritas en la foto de la hoja del cliente.
  Future<List<MedidaLeida>> leerHoja(Uint8List jpg) async {
    _contarUso();
    final esquema = Schema.object(
      properties: {
        'medidas': Schema.array(
          items: Schema.object(
            properties: {
              'ancho': Schema.number(),
              'alto': Schema.number(),
              'piezas': Schema.integer(),
              'unidad': Schema.enumString(enumValues: ['cm', 'mm', 'm', 'in']),
              'nota': Schema.string(),
              'dudosa': Schema.boolean(),
            },
            optionalProperties: ['piezas', 'nota', 'dudosa'],
          ),
        ),
      },
    );
    final respuesta = await _conRespaldo(
      (m) =>
          _modelo(
            m,
            config: GenerationConfig(
              responseMimeType: 'application/json',
              responseSchema: esquema,
              temperature: 0,
              thinkingConfig: pensamiento(m, leer: true),
            ),
          ).generateContent([
            Content.multi([const TextPart(PromptsIA.leerHoja), InlineDataPart('image/jpeg', jpg)]),
          ]),
    );
    return RespuestasIA.medidas(respuesta.text ?? '');
  }

  /// Entiende una cotización dictada (audio AAC grabado en el teléfono).
  Future<CotizacionVoz> cotizarPorVoz(Uint8List aac) async {
    _contarUso();
    final medida = Schema.object(
      properties: {
        'ancho': Schema.number(),
        'alto': Schema.number(),
        'piezas': Schema.integer(),
        'unidad': Schema.enumString(enumValues: ['cm', 'mm', 'm', 'in']),
        'dudosa': Schema.boolean(),
      },
      optionalProperties: ['piezas', 'dudosa'],
    );
    final esquema = Schema.object(
      properties: {
        'transcripcion': Schema.string(),
        'cliente': Schema.string(),
        'telefono': Schema.string(),
        'material': Schema.string(),
        'instalacion': Schema.boolean(),
        'medidas': Schema.array(items: medida),
      },
    );
    final respuesta = await _conRespaldo(
      (m) =>
          _modelo(
            m,
            config: GenerationConfig(
              responseMimeType: 'application/json',
              responseSchema: esquema,
              temperature: 0,
              thinkingConfig: pensamiento(m, leer: true),
            ),
          ).generateContent([
            Content.multi([const TextPart(PromptsVoz.cotizar), InlineDataPart('audio/aac', aac)]),
          ]),
    );
    return CotizacionVoz.desdeRespuesta(respuesta.text ?? '');
  }

  /// Foto de la hoja de medidas → cotización completa: medidas, cliente,
  /// teléfono y vidrio (lo que venga escrito). Mismo formato que la voz.
  Future<CotizacionVoz> cotizarPorFoto(Uint8List jpg) async {
    _contarUso();
    final medida = Schema.object(
      properties: {
        'ancho': Schema.number(),
        'alto': Schema.number(),
        'piezas': Schema.integer(),
        'unidad': Schema.enumString(enumValues: ['cm', 'mm', 'm', 'in']),
        'nota': Schema.string(),
        'dudosa': Schema.boolean(),
      },
      optionalProperties: ['piezas', 'nota', 'dudosa'],
    );
    final esquema = Schema.object(
      properties: {
        'transcripcion': Schema.string(),
        'cliente': Schema.string(),
        'telefono': Schema.string(),
        'material': Schema.string(),
        'instalacion': Schema.boolean(),
        'medidas': Schema.array(items: medida),
      },
    );
    final respuesta = await _conRespaldo(
      (m) =>
          _modelo(
            m,
            config: GenerationConfig(
              responseMimeType: 'application/json',
              responseSchema: esquema,
              temperature: 0,
              thinkingConfig: pensamiento(m, leer: true),
            ),
          ).generateContent([
            Content.multi([const TextPart(PromptsVoz.cotizarFoto), InlineDataPart('image/jpeg', jpg)]),
          ]),
    );
    return CotizacionVoz.desdeRespuesta(respuesta.text ?? '');
  }

  /// Respuesta de texto corta (reescribir mensajes, analizar reportes).
  Future<String> texto(String prompt, {double temperatura = 0.6}) async {
    _contarUso();
    final r = await _conRespaldo(
      (m) => _modelo(
        m,
        config: GenerationConfig(temperature: temperatura, maxOutputTokens: 1024, thinkingConfig: pensamiento(m)),
      ).generateContent([Content.text(prompt)]),
    );
    return RespuestasIA.textoLimpio(r.text ?? '');
  }

  /// Conversación con el asistente; cada mensaje cuenta como un uso.
  ChatIA chat(String sistema) => ChatIA._(this, sistema);
}

class ChatIA {
  ChatIA._(this._servicio, this._sistema);

  final ServicioIA _servicio;
  final String _sistema;
  int _indiceModelo = ServicioIA._primero;
  ChatSession? _sesion;
  final List<Content> _historial = [];

  ChatSession _nuevaSesion() {
    final modelo = ServicioIA.modelos[_indiceModelo];
    return _servicio
        ._modelo(
          modelo,
          sistema: _sistema,
          config: GenerationConfig(
            temperature: 0.5,
            maxOutputTokens: 1500,
            thinkingConfig: ServicioIA.pensamiento(modelo),
          ),
        )
        .startChat(history: List.of(_historial));
  }

  /// Envía [mensaje] y va entregando la respuesta conforme llega.
  Stream<String> enviar(String mensaje) async* {
    _servicio._contarUso();
    while (true) {
      _sesion ??= _nuevaSesion();
      final buffer = StringBuffer();
      try {
        await for (final parte in _sesion!.sendMessageStream(Content.text(mensaje))) {
          final t = parte.text;
          if (t != null && t.isNotEmpty) {
            buffer.write(t);
            yield buffer.toString();
          }
        }
        ServicioIA._primero = _indiceModelo;
        _historial
          ..add(Content.text(mensaje))
          ..add(Content.model([TextPart(buffer.toString())]));
        return;
      } catch (e) {
        if (buffer.isEmpty &&
            (ServicioIA._modeloNoExiste(e) || ServicioIA._modeloOcupado(e)) &&
            _indiceModelo + 1 < ServicioIA.modelos.length) {
          _indiceModelo++;
          _sesion = null;
          continue;
        }
        rethrow;
      }
    }
  }
}

final servicioIAProvider = Provider<ServicioIA>((ref) => ServicioIA(ref.watch(preferenciasProvider)));

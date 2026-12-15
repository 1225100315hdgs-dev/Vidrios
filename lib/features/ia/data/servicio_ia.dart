import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferencias/preferencias.dart';
import '../domain/ia.dart';

/// Acceso a Gemini por Firebase AI Logic ("Gemini Developer API"): funciona
/// en el plan gratuito Spark, sin servidor propio y sin poner la clave de la
/// API dentro de la app. Solo se envía lo que el usuario pide procesar.
class ServicioIA {
  ServicioIA(this._prefs);

  final SharedPreferences? _prefs;

  /// Se prueba en orden: el alias "latest" sigue al modelo Flash vigente; si
  /// no existe en el proyecto, se usa el modelo fijo.
  static const modelos = ['gemini-flash-latest', 'gemini-2.5-flash'];
  static const _claveUso = 'ia_uso_diario';
  static const _espera = Duration(seconds: 60);

  int get usosHoy => LimiteIA.usosHoy(_prefs?.getString(_claveUso), DateTime.now());

  void _contarUso() {
    final ahora = DateTime.now();
    final guardado = _prefs?.getString(_claveUso);
    if (!LimiteIA.puedeUsar(guardado, ahora)) {
      throw Exception('Se alcanzó el límite diario de IA de este teléfono '
          '(${LimiteIA.porDia} usos). Mañana se reinicia.');
    }
    _prefs?.setString(_claveUso, LimiteIA.registrar(guardado, ahora));
  }

  static bool _modeloNoExiste(Object e) {
    final t = e.toString().toLowerCase();
    return t.contains('not found') || t.contains('404') || t.contains('is not supported');
  }

  GenerativeModel _modelo(String nombre, {String? sistema, GenerationConfig? config}) =>
      FirebaseAI.googleAI().generativeModel(
        model: nombre,
        systemInstruction: sistema == null ? null : Content.system(sistema),
        generationConfig: config,
      );

  Future<T> _conRespaldo<T>(Future<T> Function(String modelo) hacer) async {
    Object? ultimo;
    for (final m in modelos) {
      try {
        return await hacer(m).timeout(_espera);
      } catch (e) {
        ultimo = e;
        if (!_modeloNoExiste(e)) rethrow;
      }
    }
    throw ultimo ?? Exception('Sin modelo disponible');
  }

  /// Lee las medidas escritas en la foto de la hoja del cliente.
  Future<List<MedidaLeida>> leerHoja(Uint8List jpg) async {
    _contarUso();
    final esquema = Schema.object(properties: {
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
    });
    final respuesta = await _conRespaldo((m) => _modelo(
          m,
          config: GenerationConfig(
            responseMimeType: 'application/json',
            responseSchema: esquema,
            temperature: 0,
          ),
        ).generateContent([
          Content.multi([TextPart(PromptsIA.leerHoja), InlineDataPart('image/jpeg', jpg)]),
        ]));
    return RespuestasIA.medidas(respuesta.text ?? '');
  }

  /// Respuesta de texto corta (reescribir mensajes, analizar reportes).
  Future<String> texto(String prompt, {double temperatura = 0.6}) async {
    _contarUso();
    final r = await _conRespaldo((m) => _modelo(
          m,
          config: GenerationConfig(temperature: temperatura, maxOutputTokens: 1024),
        ).generateContent([Content.text(prompt)]));
    return RespuestasIA.textoLimpio(r.text ?? '');
  }

  /// Conversación con el asistente; cada mensaje cuenta como un uso.
  ChatIA chat(String sistema) => ChatIA._(this, sistema);
}

class ChatIA {
  ChatIA._(this._servicio, this._sistema);

  final ServicioIA _servicio;
  final String _sistema;
  int _indiceModelo = 0;
  ChatSession? _sesion;
  final List<Content> _historial = [];

  ChatSession _nuevaSesion() => _servicio
      ._modelo(ServicioIA.modelos[_indiceModelo],
          sistema: _sistema,
          config: GenerationConfig(temperature: 0.5, maxOutputTokens: 1500))
      .startChat(history: List.of(_historial));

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
        _historial
          ..add(Content.text(mensaje))
          ..add(Content.model([TextPart(buffer.toString())]));
        return;
      } catch (e) {
        if (buffer.isEmpty &&
            ServicioIA._modeloNoExiste(e) &&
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

final servicioIAProvider =
    Provider<ServicioIA>((ref) => ServicioIA(ref.watch(preferenciasProvider)));

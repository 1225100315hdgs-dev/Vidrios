import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/features/herramientas/domain/medicion_foto.dart';
import 'package:vidrio_presupuestos/features/ia/domain/ia.dart';

void main() {
  group('Leer hoja con IA', () {
    test('lee la respuesta JSON y convierte a centímetros', () {
      final m = RespuestasIA.medidas('''
```json
{"medidas": [
  {"ancho": 120, "alto": 90, "unidad": "cm", "piezas": 2, "nota": "baño"},
  {"ancho": "47 1/2", "alto": "30", "unidad": "in"},
  {"ancho": 1205, "alto": 905, "unidad": "mm", "dudosa": true},
  {"ancho": "x", "alto": 3},
  {"ancho": 1.2, "alto": 0.9, "unidad": "m"},
  {"ancho": 0, "alto": 50}
]}
```''');
      expect(m.map((e) => e.parametro), ['120x90x2', '120.7x76.2x1', '120.5x90.5x1', '120x90x1']);
      expect(m.first.nota, 'baño');
      expect(m[2].dudosa, isTrue);
      expect(m[1].textoCm, '120.7 × 76.2');
    });

    test('respuestas inválidas no truenan', () {
      expect(RespuestasIA.medidas('no es json'), isEmpty);
      expect(RespuestasIA.medidas('{"otra": 1}'), isEmpty);
      expect(RespuestasIA.medidas('[{"ancho": 50, "alto": 40}]').single.parametro, '50x40x1');
      expect(RespuestasIA.medidas('{"medidas": [{"ancho": 50, "alto": 40, "unidad": "yardas"}]}')
          .single.unidad, 'cm');
    });

    test('el parámetro lo entiende la cotización (con piezas)', () {
      final p = [
        const MedidaLeida(ancho: 120, alto: 90, piezas: 3),
        const MedidaLeida(ancho: 600, alto: 450, unidad: 'mm'),
      ].map((m) => m.parametro).join(',');
      expect(MedicionFoto.leerParametro(p), [(120.0, 90.0, 3), (60.0, 45.0, 1)]);
    });

    test('quita comillas del texto reescrito', () {
      expect(RespuestasIA.textoLimpio('"Hola Ana"'), 'Hola Ana');
      expect(RespuestasIA.textoLimpio('  Hola  '), 'Hola');
    });
  });

  group('Límite diario', () {
    final hoy = DateTime(2026, 12, 15, 10);

    test('cuenta los usos del día y se reinicia al día siguiente', () {
      var g = LimiteIA.registrar(null, hoy);
      g = LimiteIA.registrar(g, hoy);
      expect(LimiteIA.usosHoy(g, hoy), 2);
      expect(LimiteIA.usosHoy(g, DateTime(2026, 12, 16)), 0);
      expect(LimiteIA.puedeUsar('2026-12-15|${LimiteIA.porDia}', hoy), isFalse);
      expect(LimiteIA.puedeUsar('2026-12-14|${LimiteIA.porDia}', hoy), isTrue);
      expect(LimiteIA.usosHoy('basura', hoy), 0);
    });
  });

  group('Instrucciones y errores', () {
    test('el chat lleva el negocio y el catálogo con precios', () {
      final cat = contextoCatalogo([('Claro 6 mm', 65000, 'm²'), ('Jaladera', 12550, 'pieza')]);
      expect(cat, '• Claro 6 mm: \$650/m²\n• Jaladera: \$125.50/pieza');
      final s = PromptsIA.sistemaChat(negocio: 'Vidriería Cristal', catalogo: cat);
      expect(s, contains('Vidriería Cristal'));
      expect(s, contains('Te llamas Vidrín'));
      expect(s, contains('Claro 6 mm: \$650/m²'));
      expect(PromptsIA.sistemaChat(negocio: '', catalogo: ''), contains('sin materiales registrados'));
    });

    test('saludo de Vidrín con el primer nombre', () {
      expect(PromptsIA.saludo('Hugo Daniel'), startsWith('¡Hola, Hugo! Soy Vidrín'));
      expect(PromptsIA.saludo(''), startsWith('¡Hola! Soy Vidrín'));
    });

    test('el mensaje a mejorar conserva el texto original', () {
      final p = PromptsIA.mejorarMensaje('Hola Ana, tu folio VP-1', tono: 'más amable');
      expect(p, contains('Hola Ana, tu folio VP-1'));
      expect(p, contains('más amable'));
    });

    test('errores en palabras claras', () {
      expect(ErroresIA.mensaje(Exception('RESOURCE_EXHAUSTED: quota')), contains('límite gratuito'));
      expect(ErroresIA.mensaje(Exception('SocketException: Failed host lookup')), contains('internet'));
      expect(ErroresIA.mensaje(Exception('Firebase AI Logic API has not been used in project')),
          contains('AI Logic'));
      expect(ErroresIA.mensaje(Exception('Firebase App Check token is invalid')),
          contains('verificar este teléfono'));
      expect(ErroresIA.mensaje(Exception('algo raro')), 'La IA no respondió. Intenta de nuevo.');
      // Un 503 de Google (saturado) ya no se confunde con «IA no activada»,
      // aunque el error traiga la dirección del servicio.
      expect(
          ErroresIA.mensaje(Exception(
              'ServerException: 503 The model is overloaded https://firebasevertexai.googleapis.com/v1beta/x')),
          contains('muy ocupada'));
      expect(ErroresIA.mensaje(Exception('Error en https://firebasevertexai.googleapis.com')),
          isNot(contains('activada')));
      expect(ErroresIA.mensaje(TimeoutException('lento')), contains('tardó demasiado'));
    });
  });
}

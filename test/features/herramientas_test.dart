import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vidrio_presupuestos/features/herramientas/domain/asistente_vidrio.dart';
import 'package:vidrio_presupuestos/features/herramientas/domain/guia_cuidados.dart';
import 'package:vidrio_presupuestos/features/herramientas/domain/medicion_foto.dart';
import 'package:vidrio_presupuestos/features/herramientas/domain/mensajes_rapidos.dart';

void main() {
  group('Asistente de vidrio', () {
    test('toda combinación da una recomendación con razones', () {
      for (final e in Espacio.values) {
        for (final p in Prioridad.values) {
          for (final t in Tamano.values) {
            for (final n in [true, false]) {
              final r = AsistenteVidrio.recomendar(RespuestasAsistente(
                  espacio: e, prioridad: p, tamano: t, ninosOTransito: n));
              expect(r.razones, isNotEmpty, reason: '$e $p $t $n');
              expect(r.vidrio, isNotEmpty);
              expect(r.grosorMm, isNotEmpty);
            }
          }
        }
      }
    });

    test('baño, puerta y división siempre llevan vidrio templado', () {
      for (final e in [Espacio.bano, Espacio.puerta, Espacio.division]) {
        for (final p in Prioridad.values) {
          final r = AsistenteVidrio.recomendar(
              RespuestasAsistente(espacio: e, prioridad: p, tamano: Tamano.mediano));
          expect(r.vidrio.toLowerCase(), contains('templado'), reason: '$e $p');
          expect(r.advertencias, isNotEmpty);
        }
      }
    });

    test('barandal usa laminado', () {
      final r = AsistenteVidrio.recomendar(const RespuestasAsistente(
          espacio: Espacio.barandal, prioridad: Prioridad.estetica, tamano: Tamano.grande));
      expect(r.vidrio.toLowerCase(), contains('laminado'));
      expect(r.grosorMm, '6+6');
    });

    test('ventana con privacidad sugiere esmerilado', () {
      final r = AsistenteVidrio.recomendar(const RespuestasAsistente(
          espacio: Espacio.ventana, prioridad: Prioridad.privacidad, tamano: Tamano.chico));
      expect(r.vidrio.toLowerCase(), contains('esmerilado'));
      expect(r.grosorMm, '4');
    });

    test('el texto para el cliente incluye nombre, vidrio y negocio', () {
      final r = AsistenteVidrio.recomendar(const RespuestasAsistente(
          espacio: Espacio.mesa, prioridad: Prioridad.estetica, tamano: Tamano.grande));
      final texto = r.textoParaCliente(negocio: 'Vidriería Cristal', cliente: 'Ana');
      expect(texto, startsWith('Hola Ana,'));
      expect(texto, contains(r.titulo));
      expect(texto, endsWith('— Vidriería Cristal'));
    });
  });

  group('Guía de cuidados', () {
    test('cada tema tiene recomendaciones y cosas que evitar', () {
      expect(GuiaCuidados.temas.length, greaterThanOrEqualTo(6));
      final ids = <String>{};
      for (final t in GuiaCuidados.temas) {
        expect(ids.add(t.id), isTrue, reason: 'id repetido ${t.id}');
        expect(t.hacer, isNotEmpty);
        expect(t.evitar, isNotEmpty);
      }
    });

    test('texto completo incluye todos los temas y el negocio', () {
      final texto = GuiaCuidados.textoCompleto(negocio: 'Vidriería Cristal');
      expect(texto, startsWith('Guía de cuidados — Vidriería Cristal'));
      for (final t in GuiaCuidados.temas) {
        expect(texto, contains(t.titulo));
      }
      expect(GuiaCuidados.porId('bano')?.titulo, 'Cancel de baño');
      expect(GuiaCuidados.porId('no-existe'), isNull);
    });
  });

  group('Mensajes rápidos', () {
    test('usa solo el primer nombre del cliente y el negocio', () {
      final p = MensajesRapidos.plantillas.firstWhere((p) => p.id == 'terminado');
      final t = p.rellenar(cliente: 'Ana María López', negocio: 'Vidriería Cristal');
      expect(t, startsWith('Hola Ana,'));
      expect(t, contains('Vidriería Cristal'));
      expect(t, isNot(contains('{')));
    });

    test('sin cliente el saludo queda genérico', () {
      for (final p in MensajesRapidos.plantillas) {
        final t = p.rellenar();
        expect(t, isNot(contains('{')), reason: p.id);
        expect(t, isNot(contains('Hola ,')), reason: p.id);
      }
    });

    test('ids únicos y categorías', () {
      final ids = MensajesRapidos.plantillas.map((p) => p.id).toSet();
      expect(ids.length, MensajesRapidos.plantillas.length);
      expect(MensajesRapidos.categorias, containsAll(['Atención', 'Ventas', 'Trabajo']));
    });
  });

  group('Medición con foto', () {
    test('convierte pixeles a centímetros con la referencia', () {
      // Hoja carta (27.94 cm) mide 279.4 px → 0.1 cm por pixel.
      final m = MedicionFoto.medir(
        referencia: Referencia.hojaCartaLarga,
        refA: const Point(10, 10),
        refB: const Point(289.4, 10),
        anchoA: const Point(0, 0),
        anchoB: const Point(1200, 0),
        altoA: const Point(0, 0),
        altoB: const Point(0, 905),
      )!;
      expect(m.anchoCm, closeTo(120, 0.01));
      expect(m.altoCm, closeTo(90.5, 0.01));
      expect(m.texto, '120 × 90.5');
      expect(m.parametro, '120x90.5');
      expect(m.margenPct, lessThan(5));
    });

    test('las medidas en diagonal usan la distancia real', () {
      final m = MedicionFoto.medir(
        referencia: Referencia.personalizada(50),
        refA: const Point(0, 0),
        refB: const Point(300, 400), // 500 px = 50 cm
        anchoA: const Point(0, 0),
        anchoB: const Point(600, 800), // 1000 px = 100 cm
        altoA: const Point(0, 0),
        altoB: const Point(0, 200),
      )!;
      expect(m.anchoCm, closeTo(100, 0.01));
      expect(m.altoCm, closeTo(20, 0.01));
    });

    test('referencia demasiado pequeña no mide', () {
      expect(
        MedicionFoto.medir(
          referencia: Referencia.tarjeta,
          refA: const Point(0, 0),
          refB: const Point(20, 0),
          anchoA: const Point(0, 0),
          anchoB: const Point(500, 0),
          altoA: const Point(0, 0),
          altoB: const Point(0, 500),
        ),
        isNull,
      );
    });

    test('una referencia chica da más margen de error', () {
      Medicion medir(double refPx) => MedicionFoto.medir(
            referencia: Referencia.personalizada(10),
            refA: const Point(0, 0),
            refB: Point(refPx, 0),
            anchoA: const Point(0, 0),
            anchoB: const Point(1000, 0),
            altoA: const Point(0, 0),
            altoB: const Point(0, 800),
          )!;
      expect(medir(60).margenPct, greaterThan(medir(300).margenPct));
    });

    test('lee el parámetro de medidas de la cotización', () {
      expect(MedicionFoto.leerParametro('120x90, 60.5x45x3,abc,0x3'),
          [(120.0, 90.0, 1), (60.5, 45.0, 3)]);
      expect(MedicionFoto.leerParametro(null), isEmpty);
      expect(MedicionFoto.leerParametro(''), isEmpty);
    });
  });
}

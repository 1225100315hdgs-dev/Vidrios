import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/theme/acentos.dart';
import 'package:vidrio_presupuestos/core/theme/app_palette.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/theme/fachada_theme.dart';

/// Contraste WCAG entre dos colores.
double contraste(Color a, Color b) {
  double canal(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luz(Color c) => 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
  final la = luz(a), lb = luz(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('Tema Fachadas', () {
    test('Material 3 y extensión FachadaTheme en claro y oscuro', () {
      for (final tema in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(tema.useMaterial3, isTrue);
        expect(tema.extension<FachadaTheme>(), isNotNull);
      }
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
    });

    test('botones de al menos 48 dp', () {
      final tema = AppTheme.lightTheme;
      expect(tema.filledButtonTheme.style!.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
      expect(tema.outlinedButtonTheme.style!.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
    });
  });

  group('Contraste mínimo 4.5:1', () {
    for (final brillo in Brightness.values) {
      test('esquema ${brillo.name}', () {
        final c = AppTheme.esquema(brillo);
        expect(contraste(c.primary, c.onPrimary), greaterThan(4.5));
        expect(contraste(c.tertiary, c.onTertiary), greaterThan(4.5));
        expect(contraste(c.surface, c.onSurface), greaterThan(4.5));
        expect(contraste(c.surface, c.onSurfaceVariant), greaterThan(4.5));
        expect(contraste(c.primaryContainer, c.onPrimaryContainer), greaterThan(4.5));
      });

      test('textos sobre pared, guardapolvo, tinta, luz y cielo (${brillo.name})', () {
        // Con cualquier pintura que se elija en Apariencia.
        for (final acento in Acento.values) {
          final k = FachadaTheme.desde(AppTheme.esquema(brillo, acento), acento.pintura);
          for (final (fondo, texto) in [
            (k.muro, k.sobreMuro),
            (k.zoclo, k.sobreZoclo),
            (k.cielo, k.sobreCielo),
            (k.tinta, k.sobreTinta),
            (k.luz, k.sobreLuz),
            (k.barra, k.sobreBarra),
          ]) {
            expect(contraste(fondo, texto), greaterThan(4.5), reason: acento.name);
          }
        }
      });

      test('todas las pinturas de la calle se leen (${brillo.name})', () {
        for (final p in Pintura.values) {
          expect(contraste(p.muro(brillo), p.tinta(brillo)), greaterThan(4.5), reason: p.nombre);
          expect(contraste(p.zoclo(brillo), p.tintaZoclo(brillo)), greaterThan(4.5), reason: p.nombre);
        }
      });

      test('el color principal se lee con cualquier pintura (${brillo.name})', () {
        for (final acento in Acento.values) {
          final c = AppTheme.esquema(brillo, acento);
          expect(contraste(c.primary, c.surface), greaterThan(4.5), reason: acento.name);
          expect(contraste(c.primary, c.onPrimary), greaterThan(4.5), reason: acento.name);
        }
      });

      test('chips de estado legibles (${brillo.name})', () {
        final c = AppTheme.esquema(brillo);
        final k = FachadaTheme.desde(c);
        for (final t in [k.exito, k.advertencia, k.peligro, k.info, k.neutro]) {
          expect(contraste(t.fondo, t.contenido), greaterThan(4.5));
        }
      });
    }
  });
}

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/theme/cristal_theme.dart';

/// Contraste WCAG entre dos colores.
double contraste(Color a, Color b) {
  double canal(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  double luz(Color c) => 0.2126 * canal(c.r) + 0.7152 * canal(c.g) + 0.0722 * canal(c.b);
  final la = luz(a), lb = luz(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('Tema cristal', () {
    test('Material 3 y extensión CristalTheme en claro y oscuro', () {
      for (final tema in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(tema.useMaterial3, isTrue);
        expect(tema.extension<CristalTheme>(), isNotNull);
      }
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
    });

    test('botones de al menos 48 dp', () {
      final tema = AppTheme.lightTheme;
      expect(tema.filledButtonTheme.style!.minimumSize!.resolve({})!.height,
          greaterThanOrEqualTo(48));
      expect(tema.outlinedButtonTheme.style!.minimumSize!.resolve({})!.height,
          greaterThanOrEqualTo(48));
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

      test('texto sobre el degradado del encabezado (${brillo.name})', () {
        final c = AppTheme.esquema(brillo);
        final k = CristalTheme.desde(c);
        final texto = brillo == Brightness.dark ? c.onSurface : c.onPrimary;
        for (final color in k.encabezado) {
          expect(contraste(color, texto), greaterThan(4.5));
        }
      });

      test('texto sobre el botón ámbar de acción (${brillo.name})', () {
        final k = CristalTheme.desde(AppTheme.esquema(brillo));
        for (final color in k.accion) {
          expect(contraste(color, k.sobreAccion), greaterThan(4.5));
        }
      });

      test('chips de estado legibles (${brillo.name})', () {
        final c = AppTheme.esquema(brillo);
        final k = CristalTheme.desde(c);
        for (final t in [k.exito, k.advertencia, k.peligro, k.info]) {
          // El fondo del chip es translúcido: se compone sobre la superficie.
          final fondo = Color.alphaBlend(t.fondo, c.surface);
          expect(contraste(fondo, t.contenido), greaterThan(4.5));
        }
      });
    }
  });
}

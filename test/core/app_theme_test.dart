import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/theme/acentos.dart';
import 'package:vidrio_presupuestos/core/theme/app_palette.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/theme/showroom.dart';

void main() {
  const contraste = AppPalette.contraste;

  test('el contraste se calcula como dice WCAG', () {
    expect(contraste(Colors.black, Colors.white), closeTo(21, 0.01));
    expect(contraste(Colors.white, Colors.white), closeTo(1, 0.01));
    expect(contraste(const Color(0xFF777777), Colors.white), closeTo(4.48, 0.02));
  });

  group('Tema Showroom', () {
    test('Material 3 y extensión Showroom en claro y oscuro', () {
      for (final tema in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(tema.useMaterial3, isTrue);
        expect(tema.extension<Showroom>(), isNotNull);
        expect(tema.textTheme.bodyLarge!.fontFamily, AppTheme.letra);
      }
      expect(AppTheme.darkTheme.brightness, Brightness.dark);
      expect(AppTheme.darkTheme.extension<Showroom>()!.noche, isTrue);
    });

    test('botones de al menos 48 dp', () {
      final tema = AppTheme.lightTheme;
      expect(tema.filledButtonTheme.style!.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
      expect(tema.outlinedButtonTheme.style!.minimumSize!.resolve({})!.height, greaterThanOrEqualTo(48));
      // El área que se toca nunca baja de 48, aunque el botón se vea más chico.
      expect(tema.materialTapTargetSize, MaterialTapTargetSize.padded);
    });

    test('dentro de una hoja los campos y chips usan el fondo suave', () {
      final k = Showroom.desde(Brightness.light);
      expect(k.relleno, k.hoja);
      expect(k.dentro().relleno, k.suave);
      expect(AppTheme.enHoja(AppTheme.lightTheme).extension<Showroom>()!.relleno, k.suave);
    });
  });

  group('Color del vidrio', () {
    test('el verde natural no cambia nada y los demás giran toda la paleta', () {
      expect(Tinte.cristal.filtro, isNull);
      expect(Tinte.cristal.aplicar(AppPalette.vidrioDia), AppPalette.vidrioDia);
      for (final t in Tinte.values.where((t) => t != Tinte.cristal)) {
        expect(t.filtro, isNotNull, reason: t.name);
        expect(t.matriz, hasLength(20), reason: t.name);
        expect(t.aplicar(AppPalette.vidrioDia), isNot(AppPalette.vidrioDia), reason: t.name);
      }
    });

    test('girar el color no cambia los grises, los negros ni los blancos', () {
      for (final t in Tinte.values) {
        for (final gris in const [Colors.black, Colors.white, Color(0xFF808080)]) {
          final c = t.aplicar(gris);
          expect(c.r, closeTo(gris.r, 0.01), reason: t.name);
          expect(c.g, closeTo(gris.g, 0.01), reason: t.name);
          expect(c.b, closeTo(gris.b, 0.01), reason: t.name);
        }
      }
    });
  });

  group('Se lee con cualquier color de vidrio', () {
    for (final brillo in Brightness.values) {
      test('textos y botones (${brillo.name})', () {
        for (final acento in Acento.values) {
          final k = Showroom.desde(brillo, acento.tinte);
          for (final fondo in [k.pagina, k.fondoAlto, k.hoja, k.suave]) {
            expect(contraste(k.tinta, fondo), greaterThan(7), reason: acento.name);
          }
          expect(contraste(k.tenue, k.pagina), greaterThan(4.5), reason: acento.name);
          expect(contraste(k.tenue, k.hoja), greaterThan(4.5), reason: acento.name);
          expect(contraste(k.tenue, k.suave), greaterThan(4.5), reason: acento.name);
          expect(contraste(k.sobreAccion, k.accion), greaterThan(7), reason: acento.name);
        }
      });

      test('avance, gráficas y lo activo se distinguen de la hoja (${brillo.name})', () {
        for (final acento in Acento.values) {
          final k = Showroom.desde(brillo, acento.tinte);
          expect(contraste(k.vidrio, k.hoja), greaterThan(3), reason: acento.name);
          expect(contraste(k.contexto, k.hoja), greaterThan(3), reason: acento.name);
        }
      });

      test('esquema de Material (${brillo.name})', () {
        for (final acento in Acento.values) {
          final c = AppTheme.esquema(Showroom.desde(brillo, acento.tinte));
          for (final (fondo, texto) in [
            (c.primary, c.onPrimary),
            (c.tertiary, c.onTertiary),
            (c.surface, c.onSurface),
            (c.surface, c.onSurfaceVariant),
            (c.primaryContainer, c.onPrimaryContainer),
            (c.error, c.onError),
          ]) {
            expect(contraste(fondo, texto), greaterThan(4.5), reason: acento.name);
          }
        }
      });

      test('estados legibles (${brillo.name})', () {
        final k = Showroom.desde(brillo);
        for (final t in [k.exito, k.advertencia, k.peligro, k.info, k.neutro]) {
          expect(contraste(t.fondo, t.contenido), greaterThan(4.5));
          expect(contraste(t.contenido, k.hoja), greaterThan(4.5));
        }
      });
    }
  });
}

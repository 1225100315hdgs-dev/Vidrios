import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/widgets/moderno.dart';

void main() {
  test('cada nombre e ícono tiene siempre el mismo color de la paleta', () {
    expect(coloresPara('Rosa Díaz'), coloresPara('  rosa díaz '));
    expect(paletaViva, contains(coloresPara(Icons.handyman_rounded)));
    expect(coloresPara(Icons.handyman_rounded), coloresPara(Icons.handyman_rounded));
  });

  testWidgets('el encabezado muestra título y cifras, y el mosaico responde al toque', (tester) async {
    var tocado = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: ListView(
            children: [
              const EncabezadoHero(
                icono: Icons.people_rounded,
                titulo: 'Clientes',
                subtitulo: 'Tu cartera',
                datos: [DatoHero('12', 'Activos'), DatoHero('3', 'Nuevos')],
              ),
              CuadriculaMosaicos(
                hijos: [
                  MosaicoAcceso(
                    key: const Key('mosaico'),
                    icono: Icons.handyman_rounded,
                    titulo: 'Herramientas',
                    onTap: () => tocado = true,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Clientes'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Nuevos'), findsOneWidget);
    await tester.tap(find.byKey(const Key('mosaico')));
    expect(tocado, isTrue);
  });
}

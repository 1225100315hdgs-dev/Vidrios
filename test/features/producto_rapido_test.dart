import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vidrio_presupuestos/core/firebase/rutas_firestore.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';
import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/features/catalogo/presentation/producto_rapido.dart';

/// Alta rápida de un producto nuevo desde el presupuesto.
void main() {
  Sesion sesion(Rol rol) =>
      Sesion(estado: EstadoSesion.activa, uid: 'u1', correo: 'a@vidrio.mx', nombre: 'Hugo', negocioId: 'n1', rol: rol);

  Future<ProductoNuevo?> abrir(WidgetTester tester, FakeFirebaseFirestore db, Rol rol) async {
    ProductoNuevo? resultado;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sesionProvider.overrideWith((ref) => Stream.value(sesion(rol))),
          firestoreProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => resultado = await altaRapidaVidrio(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('producto_nombre')), 'Filtrasol bronce');
    await tester.enterText(find.byKey(const Key('producto_grosor')), '6');
    await tester.enterText(find.byKey(const Key('producto_precio')), '720');
    await tester.tap(find.byKey(const Key('producto_aceptar')));
    await tester.pumpAndSettle();
    return resultado;
  }

  testWidgets('el administrador lo guarda en el catálogo', (tester) async {
    final db = FakeFirebaseFirestore();
    final r = await abrir(tester, db, Rol.administrador);
    expect(r, isNotNull);
    expect(r!.enCatalogo, isTrue);
    expect(r.material.precioCentavos, 72000);
    final docs = await db.collection('negocios/n1/materiales').get();
    expect(docs.docs.single.data()['nombre'], 'Filtrasol bronce');
  });

  testWidgets('sin permiso de administrador se usa solo en el presupuesto', (tester) async {
    final db = FakeFirebaseFirestore();
    final r = await abrir(tester, db, Rol.cliente);
    expect(r!.enCatalogo, isFalse);
    expect(r.material.id, isEmpty);
    expect(find.byKey(const Key('producto_guardar_catalogo')), findsNothing);
    final docs = await db.collection('negocios/n1/materiales').get();
    expect(docs.docs, isEmpty);
  });

  testWidgets('pide nombre, grosor y precio', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sesionProvider.overrideWith((ref) => Stream.value(sesion(Rol.administrador))),
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(onPressed: () => altaRapidaVidrio(context), child: const Text('abrir')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('producto_aceptar')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un precio válido'), findsOneWidget);
    expect(find.text('De 1 a 50'), findsOneWidget);
  });
}

import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vidrio_presupuestos/app.dart';
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/core/errores/fallo.dart';
import 'package:vidrio_presupuestos/core/firebase/rutas_firestore.dart';
import 'package:vidrio_presupuestos/core/preferencias/preferencias.dart';
import 'package:vidrio_presupuestos/core/router/rutas.dart';
import 'package:vidrio_presupuestos/core/sesion/sesion.dart';
import 'package:vidrio_presupuestos/core/utilidades/dinero.dart';
import 'package:vidrio_presupuestos/core/utilidades/medida_texto.dart';
import 'package:vidrio_presupuestos/core/utilidades/validadores.dart';
import 'package:vidrio_presupuestos/core/widgets/barra_inferior.dart';
import 'package:vidrio_presupuestos/core/widgets/comunes.dart';
import 'package:vidrio_presupuestos/features/auth/data/auth_repositorio.dart';
import 'package:vidrio_presupuestos/features/catalogo/data/catalogo_repositorio.dart';
import 'package:vidrio_presupuestos/features/configuracion/domain/configuracion_negocio.dart';
import 'package:vidrio_presupuestos/features/firma/data/firma_repositorio.dart';
import 'package:vidrio_presupuestos/features/inicio/domain/avisos_vidrin.dart';
import 'package:vidrio_presupuestos/features/pagos/data/pagos_repositorio.dart';
import 'package:vidrio_presupuestos/features/pagos/domain/pago.dart';
import 'package:vidrio_presupuestos/features/presupuestos/data/presupuestos_repositorio.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/presentation/borrador.dart';
import 'package:vidrio_presupuestos/features/trabajo/domain/seguimiento.dart';

/// Lo que falló al usar la app completa como lo haría una vidriería, para que
/// no vuelva a pasar.
void main() {
  const dueno = Sesion(
    estado: EstadoSesion.activa,
    uid: 'u1',
    correo: 'daniel@vidrio.mx',
    nombre: 'Daniel Godoy',
    negocioId: 'n1',
    rol: Rol.administrador,
  );
  const cliente = Sesion(
    estado: EstadoSesion.activa,
    uid: 'u3',
    correo: 'ana@correo.mx',
    nombre: 'Ana López',
    negocioId: 'n1',
    rol: Rol.cliente,
    clienteId: 'c1',
  );

  Presupuesto cotizacion(String id, EstadoPresupuesto estado, {int piezas = 1}) => Presupuesto(
    id: id,
    folio: 'VP-2026-000$id',
    fecha: DateTime.now().subtract(const Duration(days: 1)),
    estado: estado,
    cliente: const {'id': 'c1', 'nombre': 'Ana López', 'telefono': '4181112233'},
    negocio: const {'nombre': 'Vidrios Centro'},
    tipoTrabajo: TipoTrabajo.ventanas,
    elementos: [
      for (var i = 0; i < piezas; i++)
        ElementoPresupuesto(
          id: 'e$i',
          nombre: 'Ventana ${i + 1}',
          materialNombre: 'Claro',
          altoCm: 100,
          anchoCm: 120,
          cantidad: 1,
          precioM2Centavos: 60000,
        ),
    ],
    parametros: const ParametrosCalculo(),
    creadoPor: 'u1',
    actualizadoEn: DateTime.now(),
  );

  group('Números como se escriben en México', () {
    test('la coma de miles no cambia la cantidad', () {
      expect(Dinero.desdeTexto(r'$1,250'), 125000);
      expect(Dinero.desdeTexto('12,500.50'), 1250050);
      expect(Numero.desdeTexto('1,200'), 1200);
      // Con uno o dos decimales, la coma es el punto.
      expect(Numero.desdeTexto('92,5'), 92.5);
      expect(Numero.desdeTexto('0,500'), 0.5);
      expect(Numero.desdeTexto('Infinity'), isNull);
      expect(Numero.desdeTexto('NaN'), isNull);
    });

    test('milímetros con coma de miles', () {
      expect(MedidaTexto.aCm('1,205mm'), 120.5);
      expect(MedidaTexto.aCm('1,205 m'), 120.5);
    });

    test('teléfonos pegados de WhatsApp o de los contactos', () {
      for (final t in ['418 123 4567', '+52 418 123 4567', '+52 1 418 123 4567', '044 418 123 4567']) {
        expect(Validadores.telefono10(t), '4181234567', reason: t);
        expect(Validadores.telefono(t), isNull, reason: t);
      }
      expect(Validadores.telefono('418 123'), isNotNull);
    });

    test('los ajustes dicen el límite con su unidad', () {
      expect(Validadores.numeroEntre('0.25', 0, 10, unidad: 'm²'), isNull);
      expect(Validadores.numeroEntre('25', 0, 10, unidad: 'm²'), 'Máximo 10 m²');
    });
  });

  group('Pagos', () {
    late FakeFirebaseFirestore db;
    setUp(() => db = FakeFirebaseFirestore());

    test('el cliente sí ve cómo va su pago', () async {
      await db.doc('negocios/n1/presupuestos/3').set(cotizacion('3', EstadoPresupuesto.aceptado).aMapa());
      await db.doc('negocios/n1/pagos/3').set({
        'clienteId': 'c1',
        'folio': 'VP-2026-0003',
        'montoCentavos': 5000,
        'totalCentavos': 10000,
        'metodo': 'transferencia',
        'entrega': 'recoger',
        'estado': 'confirmado',
      });
      final c = ProviderContainer(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          sesionProvider.overrideWith((ref) => Stream.value(cliente)),
        ],
      );
      addTearDown(c.dispose);
      final listo = Completer<List<AvisoPago>>();
      c.listen(misPagosProvider, (_, s) {
        final v = s.value;
        if (v != null && v.isNotEmpty && !listo.isCompleted) listo.complete(v);
      });
      final pagos = await listo.future.timeout(const Duration(seconds: 5));
      expect(pagos.single.estado, EstadoPago.confirmado);
    });

    test('a cada quien se le avisa lo que le toca', () {
      AvisoPago a(EstadoPago e, {int monto = 10000}) => AvisoPago(
        presupuestoId: '3',
        clienteId: 'c1',
        folio: 'VP-3',
        montoCentavos: monto,
        totalCentavos: 10000,
        metodo: MetodoPago.transferencia,
        entrega: Entrega.recoger,
        estado: e,
        nota: 'No aparece',
      );
      expect(CambiosPago.mensaje(a(EstadoPago.avisado), esAdmin: true, clienteNombre: 'Ana')!.$2, contains('Ana'));
      expect(CambiosPago.mensaje(a(EstadoPago.confirmado), esAdmin: true), isNull);
      expect(CambiosPago.mensaje(a(EstadoPago.avisado), esAdmin: false), isNull);
      expect(CambiosPago.mensaje(a(EstadoPago.confirmado), esAdmin: false)!.$2, contains('está pagado'));
      expect(CambiosPago.mensaje(a(EstadoPago.confirmado, monto: 4000), esAdmin: false)!.$2, contains('Resta'));
      expect(CambiosPago.mensaje(a(EstadoPago.rechazado), esAdmin: false)!.$2, contains('No aparece'));
    });

    test('se puede registrar el resto de un anticipo, y cada pago cuenta en su mes', () async {
      final repo = PagosRepositorio(RutasFs(db), dueno);
      final p = cotizacion('3', EstadoPresupuesto.aceptado);
      final anticipo = AvisoPago(
        presupuestoId: '3',
        clienteId: 'c1',
        folio: p.folio,
        montoCentavos: 20000,
        totalCentavos: p.totalCentavos,
        metodo: MetodoPago.transferencia,
        entrega: Entrega.recoger,
        estado: EstadoPago.confirmado,
        revisadoEn: DateTime(2026, 11, 28),
      );
      await repo.registrar(
        p,
        montoCentavos: p.totalCentavos,
        metodo: MetodoPago.efectivo,
        entrega: Entrega.recoger,
        anterior: anticipo,
      );
      final m = (await db.doc('negocios/n1/pagos/3').get()).data()!;
      final pagado = AvisoPago.desdeMapa('3', {...m, 'revisadoEn': Timestamp.fromDate(DateTime(2026, 12, 5))});
      expect(pagado.pagadoCompleto, isTrue);
      expect(pagado.anteriorCentavos, 20000);
      final noviembre = ResumenCobros.calcular([pagado], DateTime(2026, 11, 30));
      final diciembre = ResumenCobros.calcular([pagado], DateTime(2026, 12, 23));
      expect(noviembre.cobradoMesCentavos, 20000);
      expect(diciembre.cobradoMesCentavos, p.totalCentavos - 20000);
      expect(diciembre.porCobrarCentavos, 0);
      // Lo que se canceló ya no está por cobrar.
      expect(ResumenCobros.calcular([anticipo], DateTime(2026, 12, 1), canceladas: {'3'}).porCobrarCentavos, 0);
      expect(ResumenCobros.calcular([anticipo], DateTime(2026, 12, 1)).porCobrarCentavos, greaterThan(0));
    });
  });

  group('Textos que no se contradicen', () {
    test('si pasa a recoger, nadie habla de instalación', () {
      const e = EtapaTrabajo.instalacion;
      expect(e.nombre(recoger: true), 'Listo para recoger');
      expect(e.explica(recoger: true), isNot(contains('instala')));
      final m = e.mensajeCliente(cliente: 'Ana López', folio: 'VP-1', recoger: true);
      expect(m, contains('pasar por él'));
      expect(m, isNot(contains('instalación')));
      expect(EtapaTrabajo.corte.mensajeCliente(cliente: 'Ana', folio: 'VP-1', recoger: true), contains('pases por él'));
      expect(e.mensajeCliente(cliente: 'Ana', folio: 'VP-1'), contains('instalación'));
    });

    test('con un pago por confirmar no está todo en orden', () {
      List<AvisoVidrin> avisos(int pagos) => AvisosVidrin.calcular(
        presupuestos: const [],
        ventas: const [],
        visitas: const [],
        ahora: DateTime(2026, 12, 23),
        rutaPresupuesto: (id) => '/p/$id',
        rutaAgenda: '/a',
        rutaPresupuestos: '/p',
        pagosPorRevisar: pagos,
      );
      expect(avisos(0).single.tipo, TipoAviso.enOrden);
      expect(avisos(1).single.titulo, 'Te falta confirmar un pago');
      expect(avisos(3).single.titulo, contains('3 pagos'));
    });

    test('los errores dicen qué hacer, en español', () {
      expect(Fallo.mensajeDe(TimeoutException('x')), contains('internet'));
      expect(Fallo.mensajeFirestore('unavailable'), isNot(contains('se guardarán')));
    });
  });

  group('Datos', () {
    test('un borrador guardado sin cliente vuelve sin cliente, no con «null»', () {
      final sin = BorradorPresupuesto.nuevo(const ConfiguracionNegocio());
      expect(BorradorPresupuesto.desdeJson(sin.aJson()).cliente, isNull);
      final con = sin.copyWith(cliente: const {'id': 'c1', 'nombre': 'Ana López', 'telefono': '4181112233'});
      expect(BorradorPresupuesto.desdeJson(con.aJson()).cliente!['nombre'], 'Ana López');
    });

    test('el catálogo de ejemplo no se repite ni pisa tus precios', () async {
      final db = FakeFirebaseFirestore();
      final repo = CatalogoRepositorio(RutasFs(db), dueno);
      final n = await repo.cargarEjemplo();
      expect(n, greaterThan(10));
      final antes = await db.collection('negocios/n1/materiales').get();
      await antes.docs.first.reference.update({'precioCentavos': 12345});
      expect(await repo.cargarEjemplo(), 0);
      final despues = await db.collection('negocios/n1/materiales').get();
      expect(despues.docs.length, antes.docs.length);
      expect(despues.docs.firstWhere((d) => d.id == antes.docs.first.id).data()['precioCentavos'], 12345);
    });

    test('un folio temporal se cambia una sola vez', () async {
      final db = FakeFirebaseFirestore();
      final repo = PresupuestosRepositorio(RutasFs(db), dueno);
      final p = cotizacion('9', EstadoPresupuesto.pendiente).copyWith(folio: 'TMP-ABC123', folioTemporal: true);
      await db.doc('negocios/n1/presupuestos/9').set(p.aMapa());
      const config = ConfiguracionNegocio();
      await repo.asignarFoliosPendientes(config);
      await repo.asignarFoliosPendientes(config);
      final d = (await db.doc('negocios/n1/presupuestos/9').get()).data()!;
      expect(d['folio'], endsWith('-0001'));
      expect(d['folioTemporal'], isFalse);
      expect((await db.doc('negocios/n1/configuracion/contadores').get()).data()!['presupuestos'], 1);
    });

    test('al eliminar la vidriería no queda nada guardado', () async {
      final db = FakeFirebaseFirestore();
      final rutas = RutasFs(db);
      await rutas.negocio('n1').set({'nombre': 'Vidrios Centro', 'duenoUid': 'u1', 'eliminando': false});
      await rutas.miembro('u1').set({'negocioId': 'n1', 'rol': 'admin'});
      await rutas.miembro('u3').set({'negocioId': 'n1', 'rol': 'cliente', 'clienteId': 'c1'});
      await rutas.usuarios('n1').doc('u1').set({'nombre': 'Daniel'});
      await rutas.usuarios('n1').doc('u3').set({'nombre': 'Ana'});
      await rutas.configuracion('n1').set({'nombre': 'Vidrios Centro'});
      await rutas.contadores('n1').set({'presupuestos': 3});
      await db.doc('negocios/n1/configuracion/cobro').set({'clabe': ''});
      await db.doc('negocios/n1/presupuestos/3').set(cotizacion('3', EstadoPresupuesto.aceptado).aMapa());
      await db.doc('negocios/n1/pagos/3').set({'montoCentavos': 1});
      await db.doc('negocios/n1/firmas/3').set({'nombre': 'Ana'});
      await CatalogoRepositorio(rutas, dueno).cargarEjemplo();
      await AuthRepositorio(_Cuenta(), rutas).eliminarCuenta(contrasena: 'clave12345', sesion: dueno);
      for (final c in [
        'negocios',
        'miembros',
        'negocios/n1/usuarios',
        'negocios/n1/configuracion',
        'negocios/n1/presupuestos',
        'negocios/n1/pagos',
        'negocios/n1/firmas',
        'negocios/n1/materiales',
        'negocios/n1/accesorios',
        'negocios/n1/bitacora',
      ]) {
        expect((await db.collection(c).get()).docs, isEmpty, reason: c);
      }
    });

    test('la firma se guarda y se vuelve a leer', () async {
      final repo = FirmaRepositorio(RutasFs(FakeFirebaseFirestore()), cliente);
      final png = Uint8List.fromList(List.generate(200, (i) => i));
      await repo.guardar('3', 'Ana López', png);
      final f = await repo.leer('3');
      expect(f!.nombre, 'Ana López');
      expect(f.png, png);
    });
  });

  group('Pantallas', () {
    late SharedPreferences prefs;
    late FakeFirebaseFirestore db;

    Future<GoRouter> abre(WidgetTester t, {Map<String, Object> guardado = const {}}) async {
      SharedPreferences.setMockInitialValues({'vidrin_saludo_visto': true, ...guardado});
      prefs = await SharedPreferences.getInstance();
      db = FakeFirebaseFirestore();
      await db.doc('negocios/n1/presupuestos/1').set(cotizacion('1', EstadoPresupuesto.borrador, piezas: 2).aMapa());
      await t.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            arranqueProvider.overrideWith((ref) async => Arranque(preferencias: prefs)),
            sesionProvider.overrideWith((ref) => Stream.value(dueno)),
            firestoreProvider.overrideWithValue(db),
          ],
          child: const VidrioApp(),
        ),
      );
      await t.pumpAndSettle();
      return GoRouter.of(t.element(find.byType(BarraInferior)));
    }

    Future<int> piezasGuardadas() async =>
        ((await db.doc('negocios/n1/presupuestos/1').get()).data()!['elementos'] as List).length;

    testWidgets('el último cambio de un borrador no se pierde al salir', (t) async {
      final router = await abre(t);
      router.push(Rutas.presupuestoEditar('1'));
      await t.pumpAndSettle();
      final quitar = find.byKey(const Key('pieza_quitar_2'));
      await t.ensureVisible(quitar);
      await t.pumpAndSettle();
      await t.tap(quitar);
      await t.pump();
      // Regresa enseguida, antes de que tocara guardar.
      router.pop();
      await t.pumpAndSettle();
      expect(await piezasGuardadas(), 1);
      // Y el aviso con «Deshacer» se fue con la pantalla.
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Deshacer'), findsNothing);
    });

    testWidgets('«Deshacer» regresa la pieza', (t) async {
      final router = await abre(t);
      router.push(Rutas.presupuestoEditar('1'));
      await t.pumpAndSettle();
      final quitar = find.byKey(const Key('pieza_quitar_2'));
      await t.ensureVisible(quitar);
      await t.pumpAndSettle();
      await t.tap(quitar);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pieza_quitar_2')), findsNothing);
      await t.tap(find.text('Deshacer'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pieza_quitar_2')), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      expect(await piezasGuardadas(), 2);
    });

    testWidgets('un cuadro libera sus campos hasta que terminó de cerrarse', (t) async {
      final campo = TextEditingController(text: 'Hola');
      late BuildContext ctx;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              ctx = c;
              return const Scaffold();
            },
          ),
        ),
      );
      showDialog<void>(
        context: ctx,
        builder: (_) => ConCampos(
          campos: [campo],
          child: AlertDialog(content: TextField(controller: campo)),
        ),
      ).ignore();
      await t.pumpAndSettle();
      Navigator.of(ctx, rootNavigator: true).pop();
      await t.pump(const Duration(milliseconds: 40));
      campo.text = 'Sigue vivo mientras se cierra';
      await t.pumpAndSettle();
      expect(() => campo.addListener(() {}), throwsFlutterError);
    });
  });
}

/// La cuenta del dueño, sin Firebase: solo lo que usa la eliminación.
class _Cuenta implements FirebaseAuth {
  @override
  User? get currentUser => _Usuario();

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Usuario implements User {
  @override
  String get uid => 'u1';

  @override
  String get email => 'daniel@vidrio.mx';

  @override
  Future<UserCredential> reauthenticateWithCredential(AuthCredential c) async => _Credencial();

  @override
  Future<void> delete() async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Credencial implements UserCredential {
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

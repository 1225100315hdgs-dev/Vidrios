import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/catalogo/data/catalogo_repositorio.dart';
import '../../features/configuracion/domain/configuracion_negocio.dart';
import '../firebase/rutas_firestore.dart';
import '../sesion/sesion.dart';
import '../utilidades/validadores.dart';

/// Modo demostración: la app funciona completa con un Firestore en memoria y
/// una sesión de administrador ficticia, sin cuenta ni consola de Firebase.
/// Sirve para probar en el teléfono. Los datos se borran al cerrar la app.
/// El botón para entrar solo aparece en modo debug (flutter run).
class ModoDemo extends Notifier<bool> {
  static bool get disponible => kDebugMode;

  @override
  bool build() => false;

  void activar() {
    if (disponible) state = true;
  }

  void salir() => state = false;
}

final modoDemoProvider = NotifierProvider<ModoDemo, bool>(ModoDemo.new);

const _negocioDemo = 'vidrieria_demo';
const _uidDemo = 'usuario_demo';

const sesionDemo = Sesion(
  estado: EstadoSesion.activa,
  uid: _uidDemo,
  correo: 'demo@vidrio.mx',
  nombre: 'Usuario Demo',
  negocioId: _negocioDemo,
  rol: Rol.administrador,
);

/// Base en memoria con una vidriería de ejemplo: configuración, catálogo y
/// dos clientes. Se crea una vez por ejecución de la app.
final baseDemoProvider = Provider<FakeFirebaseFirestore>((ref) {
  final db = FakeFirebaseFirestore();
  unawaited(_sembrar(db));
  return db;
});

Future<void> _sembrar(FakeFirebaseFirestore db) async {
  final rutas = RutasFs(db);
  final ahora = Timestamp.now();
  await rutas.negocios.doc(_negocioDemo).set({
    'nombre': 'Vidriería Demo',
    'duenoUid': _uidDemo,
    'plan': 'gratis',
    'eliminando': false,
    'creadoEn': ahora,
  });
  await rutas.miembro(_uidDemo).set({'negocioId': _negocioDemo, 'rol': 'admin'});
  await rutas.usuarios(_negocioDemo).doc(_uidDemo).set({
    'nombre': sesionDemo.nombre,
    'correo': sesionDemo.correo,
    'rol': 'admin',
    'activo': true,
    'aceptoLegalesVersion': 'demo',
    'creadoEn': ahora,
  });
  await rutas
      .configuracion(_negocioDemo)
      .set(
        const ConfiguracionNegocio(
          nombre: 'Vidriería Demo',
          direccion: 'Calle Hidalgo 123, Dolores Hidalgo, Gto.',
          telefono: '4181234567',
          correo: 'demo@vidrio.mx',
        ).aMapa(),
      );
  await CatalogoRepositorio(rutas, sesionDemo).cargarEjemplo();
  for (final (nombre, telefono) in [('Laura Méndez', '4181112233'), ('Carlos Ramírez', '4184445566')]) {
    await rutas.clientes(_negocioDemo).add({
      'nombre': nombre,
      'nombreBusqueda': Validadores.normalizar(nombre),
      'telefono': telefono,
      'correo': '',
      'direccion': '',
      'rfc': '',
      'notas': 'Cliente de ejemplo',
      'archivado': false,
      'creadoPor': _uidDemo,
      'creadoEn': ahora,
    });
  }
}

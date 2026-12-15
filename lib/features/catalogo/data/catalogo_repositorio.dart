import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/dinero.dart';
import '../domain/catalogo.dart';
import '../../../core/firebase/sin_conexion.dart';

/// Materiales y accesorios. Escribir es solo del administrador (reglas).
class CatalogoRepositorio {
  CatalogoRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n {
    final n = _sesion.negocioId;
    if (n == null) throw const Fallo('Sesión no disponible.');
    return n;
  }

  Stream<List<MaterialCatalogo>> materiales({bool soloActivos = false}) {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.materiales(_n).orderBy('nombre').snapshots().map((s) => s.docs
        .map((d) => MaterialCatalogo.desdeMapa(d.id, d.data()))
        .where((m) => !soloActivos || m.activo)
        .toList());
  }

  Stream<List<Accesorio>> accesorios({bool soloActivos = false}) {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.accesorios(_n).orderBy('nombre').snapshots().map((s) => s.docs
        .map((d) => Accesorio.desdeMapa(d.id, d.data()))
        .where((a) => !soloActivos || a.activo)
        .toList());
  }

  /// Costo de compra (solo administrador; el empleado no lo puede leer).
  Future<int?> costoMaterial(String materialId) async {
    final d = await _rutas.costoMaterial(_n, materialId).get();
    return (d.data()?['costoCentavos'] as num?)?.toInt();
  }

  String nuevoIdMaterial() => _rutas.materiales(_n).doc().id;
  String nuevoIdAccesorio() => _rutas.accesorios(_n).doc().id;

  Future<void> guardarMaterial(
    MaterialCatalogo m, {
    int? costoCentavos,
    int? precioAnteriorCentavos,
  }) async {
    try {
      final ref = _rutas.materiales(_n).doc(m.id);
      final lote = _rutas.db.batch()..set(ref, m.aMapa());
      if (costoCentavos != null) {
        lote.set(_rutas.costoMaterial(_n, m.id), {
          'costoCentavos': costoCentavos,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }
      final cambioPrecio = precioAnteriorCentavos != null &&
          precioAnteriorCentavos != m.precioCentavos;
      if (cambioPrecio) {
        lote.set(ref.collection('historialPrecios').doc(), {
          'precioAnteriorCentavos': precioAnteriorCentavos,
          'precioNuevoCentavos': m.precioCentavos,
          'usuarioId': _sesion.uid,
          'usuarioNombre': _sesion.nombre ?? '',
          'fecha': FieldValue.serverTimestamp(),
        });
      }
      Bitacora.enLote(lote, _rutas, _sesion,
          accion: precioAnteriorCentavos == null
              ? 'crear'
              : (cambioPrecio ? 'cambio_precio' : 'editar'),
          coleccion: 'materiales',
          documentoId: m.id,
          antes: cambioPrecio ? Dinero.aTextoPlano(precioAnteriorCentavos) : '',
          despues: '${m.nombre}: ${Dinero.aTextoPlano(m.precioCentavos)}');
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> guardarAccesorio(Accesorio a, {int? precioAnteriorCentavos}) async {
    try {
      final lote = _rutas.db.batch()
        ..set(_rutas.accesorios(_n).doc(a.id), a.aMapa());
      final cambio = precioAnteriorCentavos != null &&
          precioAnteriorCentavos != a.precioCentavos;
      Bitacora.enLote(lote, _rutas, _sesion,
          accion: precioAnteriorCentavos == null
              ? 'crear'
              : (cambio ? 'cambio_precio' : 'editar'),
          coleccion: 'accesorios',
          documentoId: a.id,
          antes: cambio ? Dinero.aTextoPlano(precioAnteriorCentavos) : '',
          despues: '${a.nombre}: ${Dinero.aTextoPlano(a.precioCentavos)}');
      await lote.commit().sinEsperarServidor();
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> cambiarActivo({
    required String coleccion,
    required String id,
    required String nombre,
    required bool activo,
  }) async {
    final col = coleccion == 'materiales'
        ? _rutas.materiales(_n)
        : _rutas.accesorios(_n);
    final lote = _rutas.db.batch()
      ..update(col.doc(id), {
        'activo': activo,
        'actualizadoEn': FieldValue.serverTimestamp(),
      });
    Bitacora.enLote(lote, _rutas, _sesion,
        accion: activo ? 'activar' : 'desactivar',
        coleccion: coleccion,
        documentoId: id,
        despues: nombre);
    await lote.commit().sinEsperarServidor();
  }

  /// Datos semilla: materiales y accesorios de ejemplo con un toque.
  Future<void> cargarEjemplo() async {
    final ahora = DateTime.now();
    final lote = _rutas.db.batch();
    final materiales = [
      ('Vidrio claro', 'Vidrio', 'Claro', 6.0, 45000, UnidadMedida.m2),
      ('Vidrio templado', 'Vidrio', 'Templado', 9.0, 135000, UnidadMedida.m2),
      ('Vidrio esmerilado', 'Vidrio', 'Esmerilado', 6.0, 62000, UnidadMedida.m2),
      ('Vidrio tintex', 'Vidrio', 'Tintex', 6.0, 58000, UnidadMedida.m2),
      ('Vidrio filtrasol', 'Vidrio', 'Filtrasol', 6.0, 60000, UnidadMedida.m2),
      ('Espejo', 'Espejo', 'Espejo', 4.0, 52000, UnidadMedida.m2),
      ('Perfil de aluminio', 'Aluminio', '', 0.0, 18000, UnidadMedida.metroLineal),
      ('Silicón transparente', 'Silicón', '', 0.0, 9500, UnidadMedida.cartucho),
    ];
    for (final (nombre, cat, tipo, grosor, precio, unidad) in materiales) {
      final ref = _rutas.materiales(_n).doc();
      lote.set(
        ref,
        MaterialCatalogo(
          id: ref.id,
          nombre: nombre,
          categoria: cat,
          tipoVidrio: tipo,
          grosorMm: grosor,
          precioCentavos: precio,
          unidad: unidad,
          hojaAltoCm: cat == 'Vidrio' || cat == 'Espejo' ? 180 : null,
          hojaAnchoCm: cat == 'Vidrio' || cat == 'Espejo' ? 260 : null,
          largoTramoCm: cat == 'Aluminio' ? 610 : null,
          actualizadoEn: ahora,
        ).aMapa(),
      );
    }
    final accesorios = [
      ('Bisagra para cancel', 'Bisagras', 32000),
      ('Jaladera de acero 30 cm', 'Jaladeras', 28000),
      ('Chapa para puerta de vidrio', 'Chapas', 65000),
      ('Riel corredizo', 'Rieles', 21000),
      ('Rodamiento para cancel', 'Rodamientos', 9000),
      ('Tornillo con taquete', 'Tornillos', 300),
      ('Empaque vinílico (metro)', 'Empaques', 1800),
    ];
    for (final (nombre, cat, precio) in accesorios) {
      final ref = _rutas.accesorios(_n).doc();
      lote.set(
          ref,
          Accesorio(
                  id: ref.id,
                  nombre: nombre,
                  categoria: cat,
                  precioCentavos: precio,
                  actualizadoEn: ahora)
              .aMapa());
    }
    Bitacora.enLote(lote, _rutas, _sesion,
        accion: 'catalogo_ejemplo',
        coleccion: 'materiales',
        documentoId: '-',
        despues: '${materiales.length} materiales, ${accesorios.length} accesorios');
    await lote.commit().sinEsperarServidor();
  }
}

final catalogoRepositorioProvider = Provider<CatalogoRepositorio>((ref) =>
    CatalogoRepositorio(
        ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

final materialesActivosProvider = StreamProvider<List<MaterialCatalogo>>(
    (ref) => ref.watch(catalogoRepositorioProvider).materiales(soloActivos: true));

final accesoriosActivosProvider = StreamProvider<List<Accesorio>>(
    (ref) => ref.watch(catalogoRepositorioProvider).accesorios(soloActivos: true));

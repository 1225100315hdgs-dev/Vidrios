import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../demo/modo_demo.dart';

/// Acceso a Firestore (se reemplaza por FakeFirebaseFirestore en pruebas).
/// Firestore real, o uno en memoria si está activo el modo demostración.
final firestoreProvider = Provider<FirebaseFirestore>((ref) =>
    ref.watch(modoDemoProvider) ? ref.watch(baseDemoProvider) : FirebaseFirestore.instance);

typedef Col = CollectionReference<Map<String, dynamic>>;
typedef Doc = DocumentReference<Map<String, dynamic>>;

/// Rutas de Firestore. Todo lo del negocio vive dentro de
/// negocios/{negocioId}/…, así los datos de cada vidriería están aislados.
class RutasFs {
  RutasFs(this.db);
  final FirebaseFirestore db;

  // Fuera del negocio
  Doc negocio(String n) => db.collection('negocios').doc(n);
  Col get negocios => db.collection('negocios');
  Doc miembro(String uid) => db.collection('miembros').doc(uid);
  Col get miembros => db.collection('miembros');
  Doc invitacion(String codigo) => db.collection('invitaciones').doc(codigo);
  Col get invitaciones => db.collection('invitaciones');
  Col get publicos => db.collection('publicos');

  // Dentro del negocio
  Col usuarios(String n) => negocio(n).collection('usuarios');
  Col clientes(String n) => negocio(n).collection('clientes');
  Col materiales(String n) => negocio(n).collection('materiales');
  Doc costoMaterial(String n, String materialId) =>
      materiales(n).doc(materialId).collection('privado').doc('costos');
  Col accesorios(String n) => negocio(n).collection('accesorios');
  Col presupuestos(String n) => negocio(n).collection('presupuestos');
  Col ventas(String n) => negocio(n).collection('ventas');
  Col bitacora(String n) => negocio(n).collection('bitacora');
  Col trabajos(String n) => negocio(n).collection('trabajos');
  Col fotosMedidas(String n) => negocio(n).collection('fotosMedidas');
  Doc fotoMedidaCompleta(String n, String id) =>
      fotosMedidas(n).doc(id).collection('completa').doc('foto');
  Doc fotoTrabajo(String n, String trabajoId, String cual) =>
      trabajos(n).doc(trabajoId).collection('fotos').doc(cual);
  Col seguimiento(String n) => negocio(n).collection('seguimiento');
  Col visitas(String n) => negocio(n).collection('visitas');
  Col puntos(String n) => negocio(n).collection('puntos');
  Col inventario(String n) => negocio(n).collection('inventario');
  Col firmas(String n) => negocio(n).collection('firmas');
  Doc configuracion(String n) =>
      negocio(n).collection('configuracion').doc('negocio');
  /// Liga de pago y cuenta para transferencias (la ven los clientes con cuenta).
  Doc datosCobro(String n) => negocio(n).collection('configuracion').doc('cobro');
  /// Avisos de pago de los clientes: uno por cotización (id = presupuestoId).
  Col pagos(String n) => negocio(n).collection('pagos');
  Doc contadores(String n) =>
      negocio(n).collection('configuracion').doc('contadores');
}

final rutasFsProvider =
    Provider<RutasFs>((ref) => RutasFs(ref.watch(firestoreProvider)));

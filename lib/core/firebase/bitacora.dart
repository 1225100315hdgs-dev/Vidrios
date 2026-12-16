import 'package:cloud_firestore/cloud_firestore.dart';

import '../sesion/sesion.dart';
import 'rutas_firestore.dart';

/// Bitácora de cambios importantes: negocios/{n}/bitacora.
/// Las reglas solo permiten CREAR entradas (nadie las edita ni las borra).
class Bitacora {
  Bitacora._();

  static Map<String, dynamic> entrada({
    required Sesion sesion,
    required String accion,
    required String coleccion,
    required String documentoId,
    String antes = '',
    String despues = '',
  }) =>
      {
        'usuarioId': sesion.uid,
        'usuarioNombre': sesion.nombre ?? sesion.correo ?? '',
        'accion': accion,
        'coleccion': coleccion,
        'documentoId': documentoId,
        'antes': antes,
        'despues': despues,
        'fecha': FieldValue.serverTimestamp(),
      };

  static void enLote(
    WriteBatch lote,
    RutasFs rutas,
    Sesion sesion, {
    required String accion,
    required String coleccion,
    required String documentoId,
    String antes = '',
    String despues = '',
  }) {
    // La bitácora es del negocio: los clientes no escriben en ella.
    if (sesion.rol == Rol.cliente) return;
    lote.set(
      rutas.bitacora(sesion.negocioId!).doc(),
      entrada(
        sesion: sesion,
        accion: accion,
        coleccion: coleccion,
        documentoId: documentoId,
        antes: antes,
        despues: despues,
      ),
    );
  }

  static void enTransaccion(
    Transaction tx,
    RutasFs rutas,
    Sesion sesion, {
    required String accion,
    required String coleccion,
    required String documentoId,
    String despues = '',
  }) {
    tx.set(
      rutas.bitacora(sesion.negocioId!).doc(),
      entrada(
        sesion: sesion,
        accion: accion,
        coleccion: coleccion,
        documentoId: documentoId,
        despues: despues,
      ),
    );
  }
}

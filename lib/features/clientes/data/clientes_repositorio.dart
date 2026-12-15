import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errores/fallo.dart';
import '../../../core/firebase/bitacora.dart';
import '../../../core/firebase/rutas_firestore.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/utilidades/validadores.dart';
import '../domain/cliente.dart';
import '../../../core/firebase/sin_conexion.dart';

/// Resultado de eliminar: si tenía presupuestos se archiva en su lugar.
enum ResultadoBaja { eliminado, archivado }

class ClientesRepositorio {
  ClientesRepositorio(this._rutas, this._sesion);

  final RutasFs _rutas;
  final Sesion _sesion;

  String get _n {
    final n = _sesion.negocioId;
    if (n == null) throw const Fallo('Sesión no disponible.');
    return n;
  }

  Stream<List<Cliente>> clientes({bool incluirArchivados = false}) {
    if (_sesion.negocioId == null) return Stream.value(const []);
    return _rutas.clientes(_n).orderBy('nombreBusqueda').snapshots().map(
        (s) => s.docs
            .map((d) => Cliente.desdeMapa(d.id, d.data()))
            .where((c) => incluirArchivados || !c.archivado)
            .toList());
  }

  Stream<Cliente?> observar(String id) => _rutas
      .clientes(_n)
      .doc(id)
      .snapshots()
      .map((d) => d.exists ? Cliente.desdeMapa(d.id, d.data()!) : null);

  /// Detección de duplicados: cliente con el mismo teléfono (o null).
  Future<Cliente?> buscarPorTelefono(String telefono, {String? excepto}) async {
    final tel = Validadores.soloDigitos(telefono);
    final s = await _rutas
        .clientes(_n)
        .where('telefono', isEqualTo: tel)
        .limit(2)
        .get();
    for (final d in s.docs) {
      if (d.id != excepto) return Cliente.desdeMapa(d.id, d.data());
    }
    return null;
  }

  /// Id para un cliente nuevo (se puede usar antes de guardarlo, p. ej. sin
  /// conexión). Guárdalo con [guardar] poniendo creadoPor = uid actual.
  String nuevoId() => _rutas.clientes(_n).doc().id;

  Future<Cliente> guardar(Cliente c) async {
    try {
      final nuevo = c.id.isEmpty;
      final ref = nuevo ? _rutas.clientes(_n).doc() : _rutas.clientes(_n).doc(c.id);
      final guardado = Cliente(
        id: ref.id,
        nombre: c.nombre,
        telefono: Validadores.soloDigitos(c.telefono),
        correo: c.correo,
        direccion: c.direccion,
        rfc: c.rfc,
        notas: c.notas,
        archivado: c.archivado,
        creadoPor: nuevo ? (_sesion.uid ?? '') : c.creadoPor,
        creadoEn: c.creadoEn,
      );
      await ref.set(guardado.aMapa()).sinEsperarServidor();
      return guardado;
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  /// Solo el administrador. Si el cliente tiene presupuestos, se archiva
  /// (borrado lógico) para no romper el historial.
  Future<ResultadoBaja> eliminar(Cliente c) async {
    try {
      final usados = await _rutas
          .presupuestos(_n)
          .where('clienteId', isEqualTo: c.id)
          .limit(1)
          .get();
      final lote = _rutas.db.batch();
      final ResultadoBaja r;
      if (usados.docs.isNotEmpty) {
        lote.update(_rutas.clientes(_n).doc(c.id), {'archivado': true});
        r = ResultadoBaja.archivado;
      } else {
        lote.delete(_rutas.clientes(_n).doc(c.id));
        r = ResultadoBaja.eliminado;
      }
      Bitacora.enLote(lote, _rutas, _sesion,
          accion: r == ResultadoBaja.archivado ? 'archivar' : 'eliminar',
          coleccion: 'clientes',
          documentoId: c.id,
          antes: '${c.nombre} (${c.telefono})');
      await lote.commit().sinEsperarServidor();
      return r;
    } on FirebaseException catch (e) {
      throw Fallo(Fallo.mensajeFirestore(e.code));
    }
  }

  Future<void> desarchivar(Cliente c) async {
    await _rutas.clientes(_n).doc(c.id).update({'archivado': false}).sinEsperarServidor();
  }
}

final clientesRepositorioProvider = Provider<ClientesRepositorio>((ref) =>
    ClientesRepositorio(
        ref.watch(rutasFsProvider), ref.watch(sesionActualProvider)));

final clientesProvider = StreamProvider<List<Cliente>>(
    (ref) => ref.watch(clientesRepositorioProvider).clientes());

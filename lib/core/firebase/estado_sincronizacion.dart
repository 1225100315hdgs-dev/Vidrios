import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../sesion/sesion.dart';
import '../theme/showroom.dart';
import '../theme/iconos.dart';
import 'rutas_firestore.dart';
import 'sin_conexion.dart';

/// ¿Hay internet y cuántos cambios faltan por subir?
class EstadoSincronizacion {
  const EstadoSincronizacion({this.sinConexion = false, this.pendientes = 0});

  /// Los datos vienen de la copia del teléfono (no se alcanza el servidor).
  final bool sinConexion;

  /// Cotizaciones y clientes guardados en el teléfono que aún no se suben.
  final int pendientes;

  @override
  bool operator ==(Object other) =>
      other is EstadoSincronizacion && other.sinConexion == sinConexion && other.pendientes == pendientes;

  @override
  int get hashCode => Object.hash(sinConexion, pendientes);
}

/// Se calcula con los metadatos de Firestore (no necesita otro paquete):
/// isFromCache = sin servidor; hasPendingWrites = cambio sin subir.
final estadoSincronizacionProvider = StreamProvider.autoDispose<EstadoSincronizacion>((ref) {
  final n = ref.watch(sesionActualProvider).negocioId;
  if (n == null) return Stream.value(const EstadoSincronizacion());
  final rutas = ref.watch(rutasFsProvider);

  final salida = StreamController<EstadoSincronizacion>();
  var sinConexion = false;
  var pendPresupuestos = 0;
  var pendClientes = 0;
  void emitir() =>
      salida.add(EstadoSincronizacion(sinConexion: sinConexion, pendientes: pendPresupuestos + pendClientes));

  int pendientes(QuerySnapshot<Map<String, dynamic>> s) => s.docs.where((d) => d.metadata.hasPendingWrites).length;

  final a = rutas.presupuestos(n).snapshots(includeMetadataChanges: true).listen((s) {
    sinConexion = s.metadata.isFromCache;
    pendPresupuestos = pendientes(s);
    emitir();
  }, onError: (_) {});
  final b = rutas.clientes(n).snapshots(includeMetadataChanges: true).listen((s) {
    pendClientes = pendientes(s);
    emitir();
  }, onError: (_) {});
  ref.onDispose(() {
    a.cancel();
    b.cancel();
    salida.close();
  });
  return salida.stream.distinct();
});

/// Franja (arriba del menú inferior) que avisa "Sin internet" o "Subiendo cambios…". Aparece solo si
/// la falta de conexión dura más de 3 s (al abrir la app los primeros datos
/// siempre vienen del teléfono).
class AvisoSincronizacion extends ConsumerStatefulWidget {
  const AvisoSincronizacion({super.key});

  @override
  ConsumerState<AvisoSincronizacion> createState() => _AvisoState();
}

class _AvisoState extends ConsumerState<AvisoSincronizacion> {
  Timer? _espera;
  bool _mostrarSinConexion = false;

  @override
  void dispose() {
    _espera?.cancel();
    ConexionConocida.sinInternet = false;
    super.dispose();
  }

  void _actualizar(bool sinConexion) {
    if (!sinConexion) {
      _espera?.cancel();
      ConexionConocida.sinInternet = false;
      if (_mostrarSinConexion) setState(() => _mostrarSinConexion = false);
      return;
    }
    if (_mostrarSinConexion || (_espera?.isActive ?? false)) return;
    _espera = Timer(const Duration(seconds: 3), () {
      ConexionConocida.sinInternet = true;
      if (mounted) setState(() => _mostrarSinConexion = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(estadoSincronizacionProvider, (_, s) {
      final v = s.value;
      if (v != null) _actualizar(v.sinConexion);
    });
    final estado = ref.watch(estadoSincronizacionProvider).value ?? const EstadoSincronizacion();
    final tono = Showroom.of(context).advertencia;

    String? texto;
    IconData icono = Iconos.sinNube;
    if (_mostrarSinConexion && estado.sinConexion) {
      texto = estado.pendientes > 0
          ? 'Sin internet. ${estado.pendientes} cambio(s) guardados en el '
                'teléfono, se suben al reconectar'
          : 'Sin internet. Puedes seguir cotizando, todo se guarda en el teléfono';
    } else if (estado.pendientes > 0) {
      icono = Iconos.subir;
      texto = 'Subiendo ${estado.pendientes} cambio(s)';
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: texto == null
          ? const SizedBox(width: double.infinity)
          : Material(
              key: const Key('aviso_sincronizacion'),
              color: tono.fondo,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Row(
                  children: [
                    Icon(icono, size: 20, color: tono.contenido),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        texto,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: tono.contenido),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

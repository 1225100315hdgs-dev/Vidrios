import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferencias/preferencias.dart';
import '../../../core/sesion/sesion.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../domain/metas.dart';

/// Meta de ventas del mes, en centavos. Se guarda en este teléfono (por
/// negocio); 0 = sin meta.
class MetaMensualNotifier extends Notifier<int> {
  String get _clave => 'meta_mensual_${ref.read(sesionActualProvider).negocioId ?? ''}';

  @override
  int build() {
    ref.watch(sesionActualProvider);
    return ref.watch(preferenciasProvider)?.getInt(_clave) ?? 0;
  }

  Future<void> guardar(int centavos) async {
    state = centavos < 0 ? 0 : centavos;
    await ref.read(preferenciasProvider)?.setInt(_clave, state);
  }

  /// true solo la primera vez que se pregunta en el mes después de cumplirla
  /// (para lanzar el confeti una sola vez).
  Future<bool> celebrarSiToca(ProgresoMeta p, DateTime ahora) async {
    if (!p.cumplida) return false;
    final prefs = ref.read(preferenciasProvider);
    final clave = '${_clave}_celebrada_${Metas.claveMes(ahora)}';
    if (prefs == null || prefs.getBool(clave) == true) return false;
    await prefs.setBool(clave, true);
    return true;
  }
}

final metaMensualProvider =
    NotifierProvider<MetaMensualNotifier, int>(MetaMensualNotifier.new);

/// Todo lo de metas, calculado de las cotizaciones.
class ResumenMetas {
  const ResumenMetas(this.meta, this.racha, this.hoy, this.nivel, this.logros);
  final ProgresoMeta meta;
  final int racha;
  final int hoy;
  final Nivel nivel;
  final List<Logro> logros;

  int get logrados => logros.where((l) => l.logrado).length;
}

final resumenMetasProvider = Provider<ResumenMetas>((ref) {
  final lista = ref.watch(presupuestosProvider).value ?? const <Presupuesto>[];
  final ahora = DateTime.now();
  final meta = ProgresoMeta.calcular(lista, ref.watch(metaMensualProvider), ahora);
  return ResumenMetas(
    meta,
    Metas.racha(lista, ahora),
    Metas.cotizacionesHoy(lista, ahora),
    Nivel.de(Nivel.experiencia(lista)),
    Logro.calcular(lista, meta, ahora),
  );
});

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../preferencias/preferencias.dart';

/// Recordatorios automáticos de cotizaciones encendidos o apagados
/// (se guarda en el teléfono; encendidos por omisión).
class RecordatoriosActivos extends Notifier<bool> {
  static const clave = 'notif_recordatorios';

  @override
  bool build() => ref.watch(preferenciasProvider)?.getBool(clave) ?? true;

  Future<void> cambiar(bool activos) async {
    state = activos;
    await ref.read(preferenciasProvider)?.setBool(clave, activos);
  }
}

final recordatoriosActivosProvider =
    NotifierProvider<RecordatoriosActivos, bool>(RecordatoriosActivos.new);

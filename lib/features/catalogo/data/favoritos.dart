import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferencias/preferencias.dart';
import '../../../core/sesion/sesion.dart';

/// Productos favoritos del catálogo. Se guardan en el teléfono (por
/// usuario y negocio), así no cuestan escrituras en Firestore.
class FavoritosNotifier extends Notifier<Set<String>> {
  String? get _clave {
    final s = ref.read(sesionActualProvider);
    if (s.uid == null || s.negocioId == null) return null;
    return 'favoritos_${s.negocioId}_${s.uid}';
  }

  @override
  Set<String> build() {
    ref.watch(sesionActualProvider);
    final prefs = ref.watch(preferenciasProvider);
    final k = _clave;
    if (prefs == null || k == null) return const {};
    return (prefs.getStringList(k) ?? const []).toSet();
  }

  Future<void> alternar(String id) async {
    final nuevo = {...state};
    if (!nuevo.remove(id)) nuevo.add(id);
    state = nuevo;
    final k = _clave;
    if (k != null) {
      await ref.read(preferenciasProvider)?.setStringList(k, nuevo.toList()..sort());
    }
  }
}

final favoritosProvider =
    NotifierProvider<FavoritosNotifier, Set<String>>(FavoritosNotifier.new);

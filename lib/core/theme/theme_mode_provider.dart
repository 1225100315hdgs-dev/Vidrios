import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../preferencias/preferencias.dart';

/// Modo de tema: Sistema, Claro u Oscuro. Se guarda en SharedPreferences y
/// se recuerda al volver a abrir la app. De fábrica es Claro: de día las
/// casas se ven con todo su color.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const clave = 'modo_tema';

  @override
  ThemeMode build() {
    final guardado = ref.watch(preferenciasProvider)?.getString(clave);
    return ThemeMode.values.firstWhere((m) => m.name == guardado, orElse: () => ThemeMode.light);
  }

  Future<void> cambiar(ThemeMode modo) async {
    state = modo;
    await ref.read(preferenciasProvider)?.setString(clave, modo.name);
  }

  /// Botón sol/luna: pasa al modo contrario de lo que se ve ahora.
  Future<void> alternar(Brightness actual) => cambiar(actual == Brightness.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Nombre del modo para la interfaz.
String etiquetaModo(ThemeMode m) => switch (m) {
  ThemeMode.system => 'Automático',
  ThemeMode.light => 'Claro',
  ThemeMode.dark => 'Oscuro',
};

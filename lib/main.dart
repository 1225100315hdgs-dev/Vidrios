import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase y las preferencias se inicializan en arranqueProvider mientras
  // se muestra el Splash, para que el usuario vea algo desde el primer frame.
  runApp(const ProviderScope(child: VidrioApp()));
}

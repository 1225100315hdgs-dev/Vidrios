import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Licencias de las letras incluidas (SIL Open Font License 1.1).
  LicenseRegistry.addLicense(() async* {
    for (final (letra, archivo) in const [
      ('Big Shoulders', 'assets/fuentes/OFL-BigShoulders.txt'),
      ('Onest', 'assets/fuentes/OFL-Onest.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([letra], await rootBundle.loadString(archivo));
    }
  });
  // Firebase y las preferencias se inicializan en arranqueProvider mientras
  // se muestra el Splash, para que el usuario vea algo desde el primer frame.
  runApp(const ProviderScope(child: VidrioApp()));
}

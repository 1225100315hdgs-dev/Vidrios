import 'package:flutter/foundation.dart' show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Licencias de la letra (SIL Open Font License 1.1) y de los íconos (ISC).
  LicenseRegistry.addLicense(() async* {
    for (final (nombre, archivo) in const [
      ('Host Grotesk', 'assets/fuentes/OFL-HostGrotesk.txt'),
      ('Lucide', 'assets/fuentes/ISC-Lucide.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([nombre], await rootBundle.loadString(archivo));
    }
  });
  // Firebase y las preferencias se inicializan en arranqueProvider mientras
  // se muestra el Splash, para que el usuario vea algo desde el primer frame.
  runApp(const ProviderScope(child: VidrioApp()));
}

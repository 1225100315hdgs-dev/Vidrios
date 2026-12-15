import 'dart:async';

import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/widgets/animaciones.dart';

/// Se ejecuta antes de todas las pruebas: sin descargas de fuentes ni
/// animaciones infinitas.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppTheme.usarPoppins = false;
  // Fondo y Vidrín se mueven sin fin: apagados para que pumpAndSettle acabe.
  AnimacionesContinuas.activas = false;
  await testMain();
}

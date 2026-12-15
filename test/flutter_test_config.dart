import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';

import 'package:vidrio_presupuestos/core/theme/app_theme.dart';
import 'package:vidrio_presupuestos/core/widgets/animaciones.dart';

/// Se ejecuta antes de todas las pruebas: sin descargas de fuentes ni
/// animaciones infinitas.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Las fechas en español (Fechas.corta, etc.) necesitan sus datos cargados,
  // igual que en main().
  await initializeDateFormatting('es_MX');
  AppTheme.usarPoppins = false;
  // Fondo y Vidrín se mueven sin fin: apagados para que pumpAndSettle acabe.
  AnimacionesContinuas.activas = false;
  await testMain();
}

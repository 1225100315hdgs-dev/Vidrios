import 'dart:async';

import 'package:intl/date_symbol_data_local.dart';

import 'package:vidrio_presupuestos/core/widgets/animaciones.dart';

/// Se ejecuta antes de todas las pruebas: fechas en español y sin
/// animaciones infinitas.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // Las fechas en español (Fechas.corta, etc.) necesitan sus datos cargados,
  // igual que en main().
  await initializeDateFormatting('es_MX');
  // Fondo y Vidrín se mueven sin fin: apagados para que pumpAndSettle acabe.
  AnimacionesContinuas.activas = false;
  await testMain();
}

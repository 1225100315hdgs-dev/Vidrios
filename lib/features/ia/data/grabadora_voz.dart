import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Grabadora del sistema (Android, ver MainActivity.kt). En otras
/// plataformas [disponible] es false y la pantalla lo explica.
class GrabadoraVoz {
  const GrabadoraVoz();

  static const _canal = MethodChannel('vidrio/grabadora');

  bool get disponible => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Pide el micrófono (la primera vez sale el aviso de Android).
  Future<bool> permiso() async => await _canal.invokeMethod<bool>('permiso') ?? false;

  Future<void> iniciar() => _canal.invokeMethod<String>('iniciar');

  /// 0 a 1, para dibujar las barritas mientras se habla.
  Future<double> nivel() async => await _canal.invokeMethod<double>('nivel') ?? 0;

  /// Detiene y devuelve el audio; null si fue demasiado corto. El archivo se
  /// borra del teléfono en cuanto se lee.
  Future<Uint8List?> detener() async {
    final ruta = await _canal.invokeMethod<String>('detener');
    if (ruta == null) return null;
    final archivo = File(ruta);
    if (!await archivo.exists()) return null;
    final bytes = await archivo.readAsBytes();
    await archivo.delete();
    return bytes.length < 1500 ? null : bytes;
  }

  Future<void> cancelar() => _canal.invokeMethod<void>('cancelar');
}

final grabadoraVozProvider = Provider<GrabadoraVoz>((ref) => const GrabadoraVoz());

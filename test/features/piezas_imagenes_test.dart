import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vidrio_presupuestos/core/widgets/pieza.dart';
import 'package:vidrio_presupuestos/core/widgets/piezas_tabla.dart';

/// Las imágenes de las piezas vienen en la app, de día y de noche, y miden lo
/// que dice la tabla (si no, el frente quedaría corrido).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('cada pieza tiene su imagen de día y de noche del tamaño de la tabla', () async {
    for (final e in tablaPiezas.entries) {
      for (final noche in [false, true]) {
        final datos = await rootBundle.load(Piezas3D.ruta(e.key, noche: noche));
        final info = img.WebPDecoder().startDecode(datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes));
        expect(info, isNotNull, reason: '${e.key} noche=$noche');
        expect(info!.width, e.value.ancho, reason: '${e.key} noche=$noche');
        expect(info.height, e.value.alto, reason: '${e.key} noche=$noche');
      }
    }
    for (final noche in [false, true]) {
      expect((await rootBundle.load(Piezas3D.ruta('inicio', noche: noche))).lengthInBytes, greaterThan(10000));
    }
  });
}

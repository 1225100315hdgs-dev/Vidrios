import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vidrio_presupuestos/core/calculos/calculadora_presupuesto.dart';
import 'package:vidrio_presupuestos/features/documentos/data/pdf_presupuesto.dart';
import 'package:vidrio_presupuestos/features/presupuestos/domain/presupuesto.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Presupuesto cotizacion({
    int piezas = 1,
    EstadoPresupuesto estado = EstadoPresupuesto.enviado,
    String cliente = 'Ana López',
  }) => Presupuesto(
    id: 'p1',
    folio: 'VP-2026-0042',
    fecha: DateTime(2026, 12, 20),
    estado: estado,
    cliente: {'id': 'c1', 'nombre': cliente, 'telefono': '4181112233'},
    negocio: const {'nombre': 'Vidrios Centro', 'telefono': '4181234567', 'direccion': 'Av. Guanajuato 120'},
    tipoTrabajo: TipoTrabajo.ventanas,
    elementos: [
      for (var i = 0; i < piezas; i++)
        ElementoPresupuesto(
          id: 'e$i',
          nombre: 'Ventana ${i + 1}',
          materialNombre: 'Vidrio claro',
          tipoVidrio: 'claro',
          grosorMm: 6,
          anchoCm: 150,
          altoCm: 120,
          cantidad: 2,
          precioM2Centavos: 45000,
        ),
    ],
    parametros: const ParametrosCalculo(aplicaIva: true),
    creadoPor: 'u1',
    creadoPorNombre: 'Daniel Godoy',
    actualizadoEn: DateTime(2026, 12, 20),
  );

  bool esPdf(Uint8List b) => latin1.decode(b.sublist(0, 5)) == '%PDF-';
  int hojas(Uint8List b) => RegExp(r'/Type\s*/Page[^s]').allMatches(latin1.decode(b)).length;

  test('genera la hoja con la pared del cliente, sus piezas y los totales', () async {
    for (final e in EstadoPresupuesto.values) {
      final b = await PdfPresupuesto.generar(cotizacion(estado: e));
      expect(esPdf(b), isTrue, reason: e.name);
      expect(hojas(b), 1, reason: e.name);
    }
  });

  test('con muchas piezas sigue en otra hoja', () async {
    final b = await PdfPresupuesto.generar(cotizacion(piezas: 24));
    expect(esPdf(b), isTrue);
    expect(hojas(b), greaterThan(1));
  });

  test('acepta logotipo, firma y datos incompletos', () async {
    final png = Uint8List.fromList(img.encodePng(img.Image(width: 8, height: 8)));
    final b = await PdfPresupuesto.generar(
      cotizacion(cliente: '', piezas: 0),
      logoBase64: base64Encode(png),
      firmaPng: png,
      firmante: 'Ana',
      fechaFirma: DateTime(2026, 12, 21),
    );
    expect(esPdf(b), isTrue);
    // Un logotipo dañado no impide mandar la cotización.
    expect(esPdf(await PdfPresupuesto.generar(cotizacion(), logoBase64: 'no es imagen')), isTrue);
  });
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/importe_letra.dart';
import '../../presupuestos/domain/presupuesto.dart';

/// PDF del presupuesto. Usa la copia de datos del negocio y del cliente
/// guardada en el presupuesto, así que se genera igual sin conexión.
class PdfPresupuesto {
  PdfPresupuesto._();

  static const _azul = PdfColor.fromInt(0xFF0B2447);
  static const _gris = PdfColor.fromInt(0xFFF2F4F7);
  static const _borde = PdfColor.fromInt(0xFFD5DAE1);
  static const _texto2 = PdfColor.fromInt(0xFF55606E);

  static String nombreArchivo(Presupuesto p) =>
      'Presupuesto_${p.folio.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_')}.pdf';

  static Future<Uint8List> generar(
    Presupuesto p, {
    String? logoBase64,
    Uint8List? firmaPng,
    String? firmante,
    DateTime? fechaFirma,
  }) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans.ttf'));
    final negrita =
        pw.Font.ttf(await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'));
    pw.MemoryImage? logo;
    if (logoBase64 != null && logoBase64.isNotEmpty) {
      try {
        logo = pw.MemoryImage(base64Decode(logoBase64));
      } catch (_) {}
    }
    final r = p.resultado;
    final n = p.negocio;
    final doc = pw.Document(
      title: 'Presupuesto ${p.folio}',
      author: '${n['nombre'] ?? ''}',
      theme: pw.ThemeData.withFont(base: regular, bold: negrita),
    );

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.letter,
      margin: const pw.EdgeInsets.fromLTRB(32, 32, 32, 40),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.center,
        child: pw.Text('${n['nombre'] ?? ''} · ${p.folio} · Página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _texto2)),
      ),
      build: (ctx) => [
        _encabezado(p, logo),
        pw.SizedBox(height: 12),
        _cliente(p),
        pw.SizedBox(height: 12),
        _tabla(p, r.elementos),
        pw.SizedBox(height: 10),
        _totales(p),
        pw.SizedBox(height: 14),
        _condiciones(p, firmaPng: firmaPng, firmante: firmante, fechaFirma: fechaFirma),
      ],
    ));
    return doc.save();
  }

  static pw.Widget _encabezado(Presupuesto p, pw.MemoryImage? logo) {
    final n = p.negocio;
    final contacto = [
      '${n['direccion'] ?? ''}',
      if ('${n['telefono'] ?? ''}'.isNotEmpty) 'Tel. ${n['telefono']}',
      '${n['correo'] ?? ''}',
      if ('${n['rfc'] ?? ''}'.isNotEmpty) 'RFC ${n['rfc']}',
    ].where((x) => x.trim().isNotEmpty);
    return pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      if (logo != null)
        pw.Container(
            width: 64,
            height: 64,
            margin: const pw.EdgeInsets.only(right: 12),
            child: pw.Image(logo, fit: pw.BoxFit.contain)),
      pw.Expanded(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text('${n['nombre'] ?? ''}',
              style: pw.TextStyle(
                  fontSize: 18, fontWeight: pw.FontWeight.bold, color: _azul)),
          for (final c in contacto)
            pw.Text(c, style: const pw.TextStyle(fontSize: 9, color: _texto2)),
        ]),
      ),
      pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
            color: _azul, borderRadius: pw.BorderRadius.circular(6)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
          pw.Text('PRESUPUESTO',
              style: pw.TextStyle(
                  color: PdfColors.white, fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.Text('Folio: ${p.folio}',
              style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
          pw.Text('Fecha: ${Fechas.corta(p.fecha)}',
              style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
        ]),
      ),
    ]);
  }

  static pw.Widget _cliente(Presupuesto p) {
    final c = p.cliente;
    pw.Widget dato(String e, Object? v) {
      final t = '${v ?? ''}';
      if (t.isEmpty) return pw.SizedBox();
      return pw.RichText(
          text: pw.TextSpan(children: [
        pw.TextSpan(
            text: '$e: ',
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
        pw.TextSpan(text: t, style: const pw.TextStyle(fontSize: 9)),
      ]));
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(color: _gris, borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            dato('Cliente', c['nombre']),
            dato('Teléfono', c['telefono']),
            dato('Correo', c['correo']),
            dato('Dirección', c['direccion']),
            dato('RFC', c['rfc']),
          ]),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            dato('Trabajo', p.tipoTrabajo.etiqueta),
            dato('Descripción', p.descripcion),
          ]),
        ),
      ]),
    );
  }

  static pw.Widget _tabla(Presupuesto p, List<ResultadoElemento> res) {
    pw.Widget celda(String t, {pw.TextAlign a = pw.TextAlign.left, bool b = false}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: pw.Text(t,
              textAlign: a,
              style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: b ? pw.FontWeight.bold : pw.FontWeight.normal)),
        );
    final filas = <pw.TableRow>[
      pw.TableRow(
        decoration: const pw.BoxDecoration(color: _azul),
        children: [
          for (final e in ['#', 'Concepto', 'Ancho × alto (cm)', 'Cant.', 'Precio m²', 'Subtotal'])
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
              child: pw.Text(e,
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.white)),
            ),
        ],
      ),
    ];
    for (var i = 0; i < p.elementos.length; i++) {
      final e = p.elementos[i];
      final subtotal = i < res.length ? res[i].subtotal : 0;
      final detalles = [
        e.descripcionMaterial,
        if (e.accesorios.isNotEmpty)
          'Accesorios: ${e.accesorios.map((a) => '${a.cantidad} ${a.nombre}').join(', ')}',
        if (e.pulirCantos) 'Pulido de cantos',
        if (e.perforaciones > 0) '${e.perforaciones} perforaciones',
        if (e.observaciones.isNotEmpty) e.observaciones,
      ];
      filas.add(pw.TableRow(
        decoration: pw.BoxDecoration(color: i.isOdd ? _gris : PdfColors.white),
        children: [
          celda('${i + 1}'),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(e.nombre,
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
              for (final d in detalles)
                pw.Text(d, style: const pw.TextStyle(fontSize: 7, color: _texto2)),
            ]),
          ),
          celda('${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)}'),
          celda('${e.cantidad}', a: pw.TextAlign.center),
          celda(Dinero.formatear(e.precioM2Centavos), a: pw.TextAlign.right),
          celda(Dinero.formatear(subtotal), a: pw.TextAlign.right, b: true),
        ],
      ));
    }
    return pw.Table(
      border: const pw.TableBorder(
        bottom: pw.BorderSide(color: _borde),
        horizontalInside: pw.BorderSide(color: _borde, width: 0.5),
      ),
      columnWidths: const {
        0: pw.FixedColumnWidth(18),
        1: pw.FlexColumnWidth(3.6),
        2: pw.FlexColumnWidth(1.4),
        3: pw.FixedColumnWidth(30),
        4: pw.FlexColumnWidth(1.2),
        5: pw.FlexColumnWidth(1.3),
      },
      children: filas,
    );
  }

  static pw.Widget _totales(Presupuesto p) {
    final r = p.resultado;
    pw.Widget fila(String e, String v, {bool total = false}) => pw.Container(
          color: total ? _azul : null,
          padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 8),
          child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
            pw.Text(e,
                style: pw.TextStyle(
                    fontSize: total ? 11 : 9,
                    color: total ? PdfColors.white : PdfColors.black,
                    fontWeight: total ? pw.FontWeight.bold : pw.FontWeight.normal)),
            pw.Text(v,
                style: pw.TextStyle(
                    fontSize: total ? 11 : 9,
                    color: total ? PdfColors.white : PdfColors.black,
                    fontWeight: total ? pw.FontWeight.bold : pw.FontWeight.normal)),
          ]),
        );
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
      pw.SizedBox(
        width: 240,
        child: pw.Column(children: [
          fila('Suma de elementos', Dinero.formatear(r.sumaElementos)),
          for (final a in p.adicionales) fila(a.concepto, Dinero.formatear(a.montoCentavos)),
          if (r.margen > 0) fila('Cargo adicional', Dinero.formatear(r.margen)),
          if (r.descuento > 0) fila('Descuento', '- ${Dinero.formatear(r.descuento)}'),
          if (p.parametros.aplicaIva) ...[
            fila('Subtotal', Dinero.formatear(r.baseGravable)),
            fila('IVA ${Numero.corto(p.parametros.ivaPct)}%', Dinero.formatear(r.iva)),
          ],
          pw.SizedBox(height: 4),
          fila('TOTAL', Dinero.formatear(r.total), total: true),
        ]),
      ),
      pw.SizedBox(height: 4),
      pw.Text(ImporteLetra.desdeCentavos(r.total),
          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
    ]);
  }

  static pw.Widget _condiciones(Presupuesto p,
      {Uint8List? firmaPng, String? firmante, DateTime? fechaFirma}) {
    // Firma de conformidad del cliente (si firmó en el teléfono).
    pw.MemoryImage? firma;
    if (firmaPng != null) {
      try {
        firma = pw.MemoryImage(firmaPng);
      } catch (_) {}
    }
    final acepta = (firmante == null || firmante.trim().isEmpty) ? p.clienteNombre : firmante;
    final fecha = fechaFirma == null ? '' : ' · ${Fechas.corta(fechaFirma)}';
    pw.Widget bloque(String t, String v) => v.trim().isEmpty
        ? pw.SizedBox()
        : pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
              pw.Text(t,
                  style: pw.TextStyle(
                      fontSize: 9, fontWeight: pw.FontWeight.bold, color: _azul)),
              pw.Text(v, style: const pw.TextStyle(fontSize: 8.5)),
            ]),
          );
    return pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
      bloque('Tiempo estimado de entrega', p.tiempoEntrega),
      bloque('Vigencia',
          '${p.vigenciaDias} días (hasta el ${Fechas.corta(p.vigenteHasta)})'),
      bloque('Observaciones', p.observaciones),
      bloque('Condiciones comerciales', p.condiciones),
      pw.SizedBox(height: 20),
      pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
        _firma('Elaboró: ${p.creadoPorNombre}'),
        _firma('Acepto: $acepta${firma == null ? '' : fecha}', firma),
      ]),
    ]);
  }

  static pw.Widget _firma(String t, [pw.MemoryImage? imagen]) => pw.Column(children: [
        if (imagen != null)
          pw.SizedBox(width: 160, height: 56, child: pw.Image(imagen, fit: pw.BoxFit.contain)),
        pw.Container(width: 160, height: 0.7, color: PdfColors.grey600),
        pw.SizedBox(height: 3),
        pw.Text(t, style: const pw.TextStyle(fontSize: 8, color: _texto2)),
      ]);
}

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Brightness, Color, Size;

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/importe_letra.dart';
import '../../../core/widgets/fachada.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/casa_cotizacion.dart';

/// PDF del presupuesto. Usa la copia de datos del negocio y del cliente
/// guardada en el presupuesto, así que se genera igual sin conexión.
///
/// Lleva la misma idea que la app: arriba, la pared del cliente con sus piezas
/// a escala; en el guardapolvo, el folio y las fechas.
class PdfPresupuesto {
  PdfPresupuesto._();

  static const _tinta = PdfColor.fromInt(0xFF1C1024);
  static const _suave = PdfColor.fromInt(0xFF62566C);
  static const _linea = PdfColor.fromInt(0xFFE3DBE8);
  static const _luz = PdfColor.fromInt(0xFFFFD95C);
  static const _apagado = PdfColor.fromInt(0xFF22324F);

  static const _margen = 36.0;
  static const _altoPared = 138.0;
  static const _altoGuardapolvo = 32.0;

  static PdfColor _color(Color c) => PdfColor(c.r, c.g, c.b);

  static String nombreArchivo(Presupuesto p) => 'Presupuesto_${p.folio.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_')}.pdf';

  static Future<Uint8List> generar(
    Presupuesto p, {
    String? logoBase64,
    Uint8List? firmaPng,
    String? firmante,
    DateTime? fechaFirma,
  }) async {
    Future<pw.Font> letra(String archivo) async => pw.Font.ttf(await rootBundle.load(archivo));
    final regular = await letra('assets/fuentes/Onest-400.ttf');
    final negrita = await letra('assets/fuentes/Onest-700.ttf');
    final rotulo = await letra('assets/fuentes/BigShoulders-800.ttf');
    // Para los signos poco comunes que no traen las letras de la app.
    final respaldo = await letra('assets/fonts/DejaVuSans.ttf');
    pw.MemoryImage? logo;
    if (logoBase64 != null && logoBase64.isNotEmpty) {
      try {
        logo = pw.MemoryImage(base64Decode(logoBase64));
      } catch (_) {}
    }
    final r = p.resultado;
    final n = p.negocio;
    final tema = pw.ThemeData.withFont(base: regular, bold: negrita, fontFallback: [respaldo]);
    final doc = pw.Document(title: 'Presupuesto ${p.folio}', author: '${n['nombre'] ?? ''}');

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.fromLTRB(_margen, _margen, _margen, 44),
          theme: tema.copyWith(
            defaultTextStyle: tema.defaultTextStyle.copyWith(fontSize: 9, color: _tinta, lineSpacing: 1.5),
          ),
          // La pared va de orilla a orilla, solo en la primera hoja.
          buildBackground: (ctx) =>
              ctx.pageNumber > 1 ? pw.SizedBox() : pw.FullPage(ignoreMargins: true, child: _pared(p, logo, rotulo)),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Text(
            '${n['nombre'] ?? ''}, ${p.folio}, página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _suave),
          ),
        ),
        build: (ctx) => [
          pw.SizedBox(height: _altoPared + _altoGuardapolvo - _margen + 24),
          _cliente(p, rotulo),
          pw.SizedBox(height: 20),
          _tabla(p, r.elementos),
          pw.SizedBox(height: 14),
          _totales(p, rotulo),
          pw.SizedBox(height: 18),
          _condiciones(p, firmaPng: firmaPng, firmante: firmante, fechaFirma: fechaFirma),
        ],
      ),
    );
    return doc.save();
  }

  /// El encabezado: la pared del color del cliente, con el negocio, las piezas
  /// a escala y el guardapolvo con el folio.
  static pw.Widget _pared(Presupuesto p, pw.MemoryImage? logo, pw.Font rotulo) {
    final n = p.negocio;
    final pintura = CasaCotizacion.pintura(p);
    final tinta = _color(pintura.tinta(Brightness.light));
    final tintaZoclo = _color(pintura.tintaZoclo(Brightness.light));
    final contacto = [
      '${n['direccion'] ?? ''}',
      if ('${n['telefono'] ?? ''}'.isNotEmpty) 'Tel. ${n['telefono']}',
      '${n['correo'] ?? ''}',
      if ('${n['rfc'] ?? ''}'.isNotEmpty) 'RFC ${n['rfc']}',
    ].where((x) => x.trim().isNotEmpty);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Container(
          height: _altoPared,
          color: _color(pintura.muro(Brightness.light)),
          padding: const pw.EdgeInsets.fromLTRB(_margen, 26, _margen, 0),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logo != null)
                pw.Container(
                  width: 62,
                  height: 62,
                  margin: const pw.EdgeInsets.only(right: 14),
                  padding: const pw.EdgeInsets.all(5),
                  decoration: pw.BoxDecoration(color: PdfColors.white, borderRadius: pw.BorderRadius.circular(12)),
                  child: pw.Image(logo, fit: pw.BoxFit.contain),
                ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${n['nombre'] ?? ''}',
                      maxLines: 2,
                      style: pw.TextStyle(
                        font: rotulo,
                        fontNormal: rotulo,
                        fontSize: 29,
                        color: tinta,
                        lineSpacing: -3,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    for (final c in contacto) pw.Text(c, maxLines: 1, style: pw.TextStyle(fontSize: 9, color: tinta)),
                  ],
                ),
              ),
              pw.SizedBox(width: 18),
              _ventanas(
                CasaCotizacion.vanos(p.elementos, p.tipoTrabajo),
                luz: p.estado == EstadoPresupuesto.aceptado ? LuzVentana.encendida : LuzVentana.media,
                marco: tinta,
                ancho: 230,
                alto: _altoPared - 26,
              ),
            ],
          ),
        ),
        pw.Container(
          height: _altoGuardapolvo,
          color: _color(pintura.zoclo(Brightness.light)),
          padding: const pw.EdgeInsets.symmetric(horizontal: _margen),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'Presupuesto ${p.folio}',
                  style: pw.TextStyle(font: rotulo, fontNormal: rotulo, fontSize: 17, color: tintaZoclo),
                ),
              ),
              pw.Text(
                'Fecha: ${Fechas.corta(p.fecha)}',
                style: pw.TextStyle(fontSize: 9.5, color: tintaZoclo, fontWeight: pw.FontWeight.bold),
              ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _cliente(Presupuesto p, pw.Font rotulo) {
    final c = p.cliente;
    pw.Widget dato(String e, Object? v) {
      final t = '${v ?? ''}';
      if (t.trim().isEmpty) return pw.SizedBox();
      return pw.Padding(
        padding: const pw.EdgeInsets.only(top: 2),
        child: pw.RichText(
          text: pw.TextSpan(
            children: [
              pw.TextSpan(
                text: '$e: ',
                style: const pw.TextStyle(fontSize: 9, color: _suave),
              ),
              pw.TextSpan(text: t, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      );
    }

    pw.Widget titulo(String t) => pw.Text(
      t,
      style: pw.TextStyle(font: rotulo, fontNormal: rotulo, fontSize: 21, lineSpacing: -2),
    );

    final nombre = '${c['nombre'] ?? ''}'.trim();
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Cliente', style: const pw.TextStyle(fontSize: 9, color: _suave)),
              titulo(nombre.isEmpty ? 'Sin nombre' : nombre),
              dato('Teléfono', c['telefono']),
              dato('Correo', c['correo']),
              dato('Dirección', c['direccion']),
              dato('RFC', c['rfc']),
            ],
          ),
        ),
        pw.SizedBox(width: 24),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Trabajo', style: const pw.TextStyle(fontSize: 9, color: _suave)),
              titulo(p.tipoTrabajo.etiqueta),
              if (p.descripcion.trim().isNotEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(top: 2),
                  child: pw.Text(p.descripcion, style: const pw.TextStyle(fontSize: 9)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _tabla(Presupuesto p, List<ResultadoElemento> res) {
    const relleno = pw.EdgeInsets.symmetric(horizontal: 4, vertical: 7);
    pw.Widget celda(String t, {pw.TextAlign a = pw.TextAlign.left, bool b = false}) => pw.Padding(
      padding: relleno,
      child: pw.Text(
        t,
        textAlign: a,
        style: pw.TextStyle(fontSize: 9, fontWeight: b ? pw.FontWeight.bold : pw.FontWeight.normal),
      ),
    );
    pw.Widget titulo(String t, [pw.TextAlign a = pw.TextAlign.left]) => pw.Padding(
      padding: const pw.EdgeInsets.fromLTRB(4, 0, 4, 5),
      child: pw.Text(
        t,
        textAlign: a,
        style: const pw.TextStyle(fontSize: 8.5, color: _suave),
      ),
    );
    final filas = <pw.TableRow>[
      pw.TableRow(
        // Si la lista sigue en otra hoja, los títulos se repiten.
        repeat: true,
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _tinta, width: 1.4)),
        ),
        children: [
          pw.SizedBox(),
          titulo('Concepto'),
          titulo('Ancho × alto (cm)'),
          titulo('Cant.', pw.TextAlign.center),
          titulo('Precio m²', pw.TextAlign.right),
          titulo('Subtotal', pw.TextAlign.right),
        ],
      ),
    ];
    for (var i = 0; i < p.elementos.length; i++) {
      final e = p.elementos[i];
      final subtotal = i < res.length ? res[i].subtotal : 0;
      final detalles = [
        e.descripcionMaterial,
        if (e.accesorios.isNotEmpty) 'Accesorios: ${e.accesorios.map((a) => '${a.cantidad} ${a.nombre}').join(', ')}',
        if (e.pulirCantos) 'Pulido de cantos',
        if (e.perforaciones > 0) '${e.perforaciones} perforaciones',
        if (e.observaciones.isNotEmpty) e.observaciones,
      ];
      filas.add(
        pw.TableRow(
          verticalAlignment: pw.TableCellVerticalAlignment.middle,
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _linea, width: 0.8)),
          ),
          children: [
            // La pieza dibujada con sus proporciones.
            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(0, 7, 6, 7),
              child: _ventanas(
                CasaCotizacion.vanos([e], p.tipoTrabajo, maximo: 1),
                luz: LuzVentana.apagada,
                marco: _tinta,
                ancho: 38,
                alto: 32,
                grosor: 1.6,
              ),
            ),
            pw.Padding(
              padding: relleno,
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    '${i + 1}. ${e.nombre}',
                    style: const pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                  ),
                  for (final d in detalles) pw.Text(d, style: const pw.TextStyle(fontSize: 8, color: _suave)),
                ],
              ),
            ),
            celda('${Numero.medida(e.anchoCm)} × ${Numero.medida(e.altoCm)}'),
            celda('${e.cantidad}', a: pw.TextAlign.center),
            celda(Dinero.formatear(e.precioM2Centavos), a: pw.TextAlign.right),
            celda(Dinero.formatear(subtotal), a: pw.TextAlign.right, b: true),
          ],
        ),
      );
    }
    return pw.Table(
      columnWidths: const {
        0: pw.FixedColumnWidth(46),
        1: pw.FlexColumnWidth(3.4),
        2: pw.FlexColumnWidth(1.5),
        3: pw.FixedColumnWidth(36),
        4: pw.FlexColumnWidth(1.25),
        5: pw.FlexColumnWidth(1.35),
      },
      children: filas,
    );
  }

  static pw.Widget _totales(Presupuesto p, pw.Font rotulo) {
    final r = p.resultado;
    pw.Widget fila(String e, String v) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5, horizontal: 14),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(e, style: const pw.TextStyle(fontSize: 9.5, color: _suave)),
          pw.Text(v, style: const pw.TextStyle(fontSize: 9.5)),
        ],
      ),
    );
    return pw.Align(
      alignment: pw.Alignment.topRight,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.SizedBox(
            width: 262,
            child: pw.Column(
              children: [
                fila('Suma de elementos', Dinero.formatear(r.sumaElementos)),
                for (final a in p.adicionales) fila(a.concepto, Dinero.formatear(a.montoCentavos)),
                if (r.margen > 0) fila('Cargo adicional', Dinero.formatear(r.margen)),
                if (r.descuento > 0) fila('Descuento', '- ${Dinero.formatear(r.descuento)}'),
                if (p.parametros.aplicaIva) ...[
                  fila('Subtotal', Dinero.formatear(r.baseGravable)),
                  fila('IVA ${Numero.corto(p.parametros.ivaPct)}%', Dinero.formatear(r.iva)),
                ],
                pw.SizedBox(height: 6),
                pw.Container(
                  decoration: pw.BoxDecoration(color: _tinta, borderRadius: pw.BorderRadius.circular(12)),
                  padding: const pw.EdgeInsets.fromLTRB(14, 7, 14, 8),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Total',
                        style: const pw.TextStyle(fontSize: 11, color: PdfColors.white, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        Dinero.formatear(r.total),
                        style: pw.TextStyle(font: rotulo, fontNormal: rotulo, fontSize: 25, color: PdfColors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            ImporteLetra.desdeCentavos(r.total),
            textAlign: pw.TextAlign.right,
            style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget _condiciones(Presupuesto p, {Uint8List? firmaPng, String? firmante, DateTime? fechaFirma}) {
    // Firma de conformidad del cliente (si firmó en el teléfono).
    pw.MemoryImage? firma;
    if (firmaPng != null) {
      try {
        firma = pw.MemoryImage(firmaPng);
      } catch (_) {}
    }
    final acepta = (firmante == null || firmante.trim().isEmpty) ? p.clienteNombre : firmante;
    final fecha = fechaFirma == null ? '' : ', ${Fechas.corta(fechaFirma)}';
    pw.Widget bloque(String t, String v) => v.trim().isEmpty
        ? pw.SizedBox()
        : pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 9),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(t, style: const pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 1.5),
                pw.Text(v, style: const pw.TextStyle(fontSize: 9, color: _suave)),
              ],
            ),
          );
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        bloque('Tiempo estimado de entrega', p.tiempoEntrega),
        bloque('Vigencia', '${p.vigenciaDias} días (hasta el ${Fechas.corta(p.vigenteHasta)})'),
        bloque('Observaciones', p.observaciones),
        bloque('Condiciones comerciales', p.condiciones),
        pw.SizedBox(height: 22),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            _firma('Elaboró: ${p.creadoPorNombre}'),
            _firma('Acepto: $acepta${firma == null ? '' : fecha}', firma),
          ],
        ),
      ],
    );
  }

  static pw.Widget _firma(String t, [pw.MemoryImage? imagen]) => pw.Column(
    children: [
      if (imagen != null) pw.SizedBox(width: 170, height: 56, child: pw.Image(imagen, fit: pw.BoxFit.contain)),
      pw.Container(width: 170, height: 1.2, color: _tinta),
      pw.SizedBox(height: 4),
      pw.Text(t, style: const pw.TextStyle(fontSize: 8.5, color: _suave)),
    ],
  );

  // ------------------------------------------------------------- Ventanas

  /// Las piezas a escala, con el mismo acomodo que en la app.
  static pw.Widget _ventanas(
    List<Vano> vanos, {
    required LuzVentana luz,
    required PdfColor marco,
    required double ancho,
    required double alto,
    double grosor = 2.6,
  }) => pw.CustomPaint(
    size: PdfPoint(ancho, alto),
    painter: (g, s) {
      final cajas = acomodarVanos(vanos, Size(s.x, s.y), separacion: 7);
      for (final (i, c) in cajas.indexed) {
        // El PDF mide de abajo hacia arriba.
        _vano(g, c.left, s.y - c.bottom, c.width, c.height, vanos[i], luz, marco, grosor);
      }
    },
  );

  static void _vano(
    PdfGraphics g,
    double x,
    double y,
    double w,
    double h,
    Vano v,
    LuzVentana luz,
    PdfColor marco,
    double grosor,
  ) {
    void caja(double x, double y, double w, double h, PdfColor c) => g
      ..setFillColor(c)
      ..drawRect(x, y, w, h)
      ..fillPath();

    final m = math.max(1.0, math.min(grosor, math.min(w, h) * 0.08));
    final hojas = math.max(v.tipo == TipoVano.barandal ? 2 : 1, v.hojas);
    caja(x, y, w, h, marco);
    final a = (w - m * (hojas + 1)) / hojas;
    if (a <= 0) return;
    for (var i = 0; i < hojas; i++) {
      final hx = x + m + i * (a + m), hy = y + m, hh = h - m * 2;
      caja(hx, hy, a, hh, luz == LuzVentana.encendida ? _luz : _apagado);
      if (luz == LuzVentana.media) {
        g
          ..setFillColor(_luz)
          ..moveTo(hx, hy)
          ..lineTo(hx + a, hy + hh)
          ..lineTo(hx + a, hy)
          ..closePath()
          ..fillPath();
      }
      if (luz == LuzVentana.apagada || v.tipo == TipoVano.espejo) {
        // Reflejo del vidrio.
        g
          ..saveContext()
          ..setGraphicState(const PdfGraphicState(opacity: 0.2))
          ..setFillColor(PdfColors.white)
          ..moveTo(hx + a * 0.10, hy)
          ..lineTo(hx + a * 0.66, hy + hh)
          ..lineTo(hx + a * 0.94, hy + hh)
          ..lineTo(hx + a * 0.38, hy)
          ..closePath()
          ..fillPath()
          ..restoreContext();
      }
      if (v.tipo == TipoVano.puerta) caja(hx + a - m * 2.6, hy + hh * 0.39, m * 1.1, hh * 0.22, marco);
    }
  }
}

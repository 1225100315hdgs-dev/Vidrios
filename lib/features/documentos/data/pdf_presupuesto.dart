import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Rect, Size;

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/calculos/calculadora_presupuesto.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/utilidades/importe_letra.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/piezas_tabla.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';

/// PDF del presupuesto. Usa la copia de datos del negocio y del cliente
/// guardada en el presupuesto, así que se genera igual sin conexión.
///
/// Se ve como la app: arriba, la sala con las piezas del cliente a escala y el
/// canto del vidrio como línea; lo demás, tinta sobre blanco para que se
/// imprima bien y gaste poca tinta.
class PdfPresupuesto {
  PdfPresupuesto._();

  static final _tinta = PdfColor.fromInt(AppPalette.tintaDia.toARGB32());
  static final _suave = PdfColor.fromInt(AppPalette.tenueDia.toARGB32());
  static final _linea = PdfColor.fromInt(AppPalette.lineaDia.toARGB32());
  static final _sala = PdfColor.fromInt(AppPalette.paginaDia.toARGB32());
  static final _vidrio = PdfColor.fromInt(AppPalette.vidrioDia.toARGB32());

  static const _margen = 36.0;
  static const _altoSala = 164.0;
  static const _canto = 3.0;

  static String nombreArchivo(Presupuesto p) => 'Presupuesto_${p.folio.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_')}.pdf';

  static Future<Uint8List> generar(
    Presupuesto p, {
    String? logoBase64,
    Uint8List? firmaPng,
    String? firmante,
    DateTime? fechaFirma,
  }) async {
    Future<pw.Font> letra(String archivo) async => pw.Font.ttf(await rootBundle.load(archivo));
    final regular = await letra('assets/fuentes/HostGrotesk-400.ttf');
    final negrita = await letra('assets/fuentes/HostGrotesk-600.ttf');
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
    final vanos = PiezasCotizacion.vanos(p.elementos, p.tipoTrabajo);
    final imagenes = await _imagenes([
      ...vanos,
      for (final e in p.elementos) ...PiezasCotizacion.vanos([e], p.tipoTrabajo, maximo: 1),
    ]);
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
          // La sala va de orilla a orilla, solo en la primera hoja.
          buildBackground: (ctx) => ctx.pageNumber > 1
              ? pw.SizedBox()
              : pw.FullPage(ignoreMargins: true, child: _escena(p, logo, vanos, imagenes)),
        ),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.centerLeft,
          child: pw.Text(
            '${n['nombre'] ?? ''}, ${p.folio}, página ${ctx.pageNumber} de ${ctx.pagesCount}',
            style: pw.TextStyle(fontSize: 8, color: _suave),
          ),
        ),
        build: (ctx) => [
          pw.SizedBox(height: _altoSala + _canto - _margen + 20),
          _folio(p),
          pw.SizedBox(height: 16),
          _cliente(p),
          pw.SizedBox(height: 20),
          _tabla(p, r.elementos, imagenes),
          pw.SizedBox(height: 14),
          _totales(p),
          pw.SizedBox(height: 18),
          _condiciones(p, firmaPng: firmaPng, firmante: firmante, fechaFirma: fechaFirma),
        ],
      ),
    );
    return doc.save();
  }

  /// El encabezado: el negocio y, a la derecha, las piezas a escala paradas en
  /// la sala. Abajo, el canto del vidrio.
  static pw.Widget _escena(
    Presupuesto p,
    pw.MemoryImage? logo,
    List<Vano> vanos,
    Map<String, pw.ImageProvider> imagenes,
  ) {
    final n = p.negocio;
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
          height: _altoSala,
          color: _sala,
          child: pw.Stack(
            children: [
              pw.Positioned(
                left: PdfPageFormat.letter.width - _margen - 270,
                top: 0,
                child: _piezas(vanos, imagenes, ancho: 270, alto: _altoSala, arriba: 24, abajo: 26),
              ),
              pw.Positioned(
                left: _margen,
                top: 30,
                child: pw.SizedBox(
                  width: PdfPageFormat.letter.width - _margen * 2 - 280,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logo != null)
                        pw.Container(
                          height: 44,
                          margin: const pw.EdgeInsets.only(bottom: 9),
                          child: pw.Image(logo, fit: pw.BoxFit.contain, alignment: pw.Alignment.centerLeft),
                        ),
                      pw.Text(
                        '${n['nombre'] ?? ''}',
                        maxLines: 2,
                        style: const pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, letterSpacing: -0.4),
                      ),
                      pw.SizedBox(height: 4),
                      for (final c in contacto)
                        pw.Text(c, maxLines: 1, style: pw.TextStyle(fontSize: 9, color: _suave)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        pw.Container(height: _canto, color: _vidrio),
      ],
    );
  }

  static pw.Widget _folio(Presupuesto p) => pw.Row(
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      pw.Expanded(
        child: pw.Text(
          'Presupuesto ${p.folio}',
          style: const pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold, letterSpacing: -0.3),
        ),
      ),
      pw.Text('Fecha: ${Fechas.corta(p.fecha)}', style: pw.TextStyle(fontSize: 9.5, color: _suave)),
    ],
  );

  static pw.Widget _cliente(Presupuesto p) {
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
                style: pw.TextStyle(fontSize: 9, color: _suave),
              ),
              pw.TextSpan(text: t, style: const pw.TextStyle(fontSize: 9)),
            ],
          ),
        ),
      );
    }

    pw.Widget titulo(String t) => pw.Text(t, style: const pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold));

    final nombre = '${c['nombre'] ?? ''}'.trim();
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Cliente', style: pw.TextStyle(fontSize: 9, color: _suave)),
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
              pw.Text('Trabajo', style: pw.TextStyle(fontSize: 9, color: _suave)),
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

  static pw.Widget _tabla(Presupuesto p, List<ResultadoElemento> res, Map<String, pw.ImageProvider> imagenes) {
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
        style: pw.TextStyle(fontSize: 8.5, color: _suave),
      ),
    );
    final filas = <pw.TableRow>[
      pw.TableRow(
        // Si la lista sigue en otra hoja, los títulos se repiten.
        repeat: true,
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _tinta, width: 1)),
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
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _linea, width: 0.8)),
          ),
          children: [
            // La pieza con sus proporciones.
            _piezas(
              PiezasCotizacion.vanos([e], p.tipoTrabajo, maximo: 1),
              imagenes,
              ancho: 46,
              alto: 44,
              arriba: 5,
              abajo: 5,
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
                  for (final d in detalles) pw.Text(d, style: pw.TextStyle(fontSize: 8, color: _suave)),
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
        0: pw.FixedColumnWidth(50),
        1: pw.FlexColumnWidth(3.4),
        2: pw.FlexColumnWidth(1.5),
        3: pw.FixedColumnWidth(36),
        4: pw.FlexColumnWidth(1.25),
        5: pw.FlexColumnWidth(1.35),
      },
      children: filas,
    );
  }

  static pw.Widget _totales(Presupuesto p) {
    final r = p.resultado;
    pw.Widget fila(String e, String v) => pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.5, horizontal: 14),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(e, style: pw.TextStyle(fontSize: 9.5, color: _suave)),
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
                // Una hoja de vidrio con el total; abajo, su canto.
                pw.Container(
                  color: _sala,
                  padding: const pw.EdgeInsets.fromLTRB(14, 8, 14, 9),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text('Total', style: const pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      pw.Text(
                        Dinero.formatear(r.total),
                        style: const pw.TextStyle(fontSize: 21, fontWeight: pw.FontWeight.bold, letterSpacing: -0.4),
                      ),
                    ],
                  ),
                ),
                pw.Container(height: 2.4, color: _vidrio),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            ImporteLetra.desdeCentavos(r.total),
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontSize: 8, color: _suave),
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
                pw.Text(v, style: pw.TextStyle(fontSize: 9, color: _suave)),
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
      pw.Container(width: 170, height: 0.9, color: _tinta),
      pw.SizedBox(height: 4),
      pw.Text(t, style: pw.TextStyle(fontSize: 8.5, color: _suave)),
    ],
  );

  // --------------------------------------------------------------- Piezas

  /// Las imágenes en 3D que usa la cotización, a un tamaño que se imprime
  /// nítido sin hacer pesado el archivo.
  static Future<Map<String, pw.ImageProvider>> _imagenes(List<Vano> vanos) async {
    final r = <String, pw.ImageProvider>{};
    for (final nombre in {for (final v in vanos) Piezas3D.imagen(v)}) {
      try {
        final datos = await rootBundle.load(Piezas3D.ruta(nombre, noche: false));
        final completa = img.decodeWebP(datos.buffer.asUint8List(datos.offsetInBytes, datos.lengthInBytes));
        if (completa == null) continue;
        final chica = completa.width >= completa.height
            ? img.copyResize(completa, width: 380, interpolation: img.Interpolation.average)
            : img.copyResize(completa, height: 380, interpolation: img.Interpolation.average);
        r[nombre] = pw.RawImage(
          bytes: chica.convert(numChannels: 4).getBytes(order: img.ChannelOrder.rgba),
          width: chica.width,
          height: chica.height,
        );
      } catch (_) {
        // Sin la imagen, la pieza se dibuja como un vidrio liso.
      }
    }
    return r;
  }

  /// Las piezas a escala, con el mismo acomodo que en la app.
  static pw.Widget _piezas(
    List<Vano> vanos,
    Map<String, pw.ImageProvider> imagenes, {
    required double ancho,
    required double alto,
    double arriba = 0,
    double abajo = 0,
  }) {
    final cajas = acomodarVanos(
      [for (final v in vanos) Piezas3D.vista(v)],
      Size(ancho * 0.92, alto - arriba - abajo),
      separacion: ancho * 0.05,
      entreFilas: 14,
      centrado: ancho < 60,
    );
    pw.Widget pieza(Vano v, Rect c) {
      final nombre = Piezas3D.imagen(v);
      final f = tablaFrente(nombre);
      final imagen = imagenes[nombre];
      final ficha = tablaPiezas[nombre];
      if (imagen == null || ficha == null) {
        return pw.Positioned(
          left: c.left,
          top: c.top + arriba,
          child: pw.Container(
            width: c.width,
            height: c.height,
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              border: pw.Border.all(color: _vidrio),
            ),
          ),
        );
      }
      // El frente de la imagen cae justo en la caja de la pieza, sin deformar.
      final w = c.width / f.width, h = w * ficha.alto / ficha.ancho;
      return pw.Positioned(
        left: c.left - f.left * w,
        top: arriba + c.bottom - f.bottom * h,
        child: pw.SizedBox(
          width: w,
          height: h,
          child: pw.Image(imagen, fit: pw.BoxFit.fill),
        ),
      );
    }

    return pw.SizedBox(
      width: ancho,
      height: alto,
      child: pw.Stack(
        overflow: pw.Overflow.visible,
        children: [for (final (i, c) in cajas.indexed) pieza(vanos[i], c)],
      ),
    );
  }
}

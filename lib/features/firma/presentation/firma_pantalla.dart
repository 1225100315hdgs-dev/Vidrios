import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/limites.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/encabezado.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/primary_button.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../data/firma_repositorio.dart';

/// El cliente firma en la pantalla del teléfono para dar su conformidad con
/// la cotización. La firma aparece en el detalle y en el PDF.
class FirmaPantalla extends ConsumerStatefulWidget {
  const FirmaPantalla({super.key, required this.presupuestoId});
  final String presupuestoId;

  @override
  ConsumerState<FirmaPantalla> createState() => _FirmaPantallaState();
}

class _FirmaPantallaState extends ConsumerState<FirmaPantalla> {
  final List<List<Offset>> _trazos = [];
  final _nombre = TextEditingController();
  Size _lienzo = Size.zero;
  bool _guardando = false;
  bool _iniciado = false;

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  bool get _vacia => _trazos.every((t) => t.length < 2);

  /// Dibuja los trazos en una imagen PNG con fondo transparente.
  Future<Uint8List> _png() async {
    const escala = 2.0;
    final grabador = ui.PictureRecorder();
    final canvas = Canvas(grabador);
    canvas.scale(escala);
    _FirmaPainter.dibujar(canvas, _trazos, AppPalette.tintaDia);
    final img = await grabador.endRecording().toImage(
      (_lienzo.width * escala).ceil(),
      (_lienzo.height * escala).ceil(),
    );
    final datos = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return datos!.buffer.asUint8List();
  }

  Future<void> _guardar() async {
    if (_vacia) {
      Avisos.snack(context, 'Pide al cliente que firme en el recuadro.', error: true);
      return;
    }
    if (_nombre.text.trim().isEmpty) {
      Avisos.snack(context, 'Escribe el nombre de quien firma.', error: true);
      return;
    }
    setState(() => _guardando = true);
    // Se toman antes: si regresa mientras se guarda, la firma no se pierde.
    final repo = ref.read(firmaRepositorioProvider);
    final nombre = _nombre.text;
    try {
      final png = await _png();
      await repo.guardar(widget.presupuestoId, nombre, png);
      if (!mounted) return;
      Avisos.snack(context, 'Firma guardada.');
      context.pop();
    } catch (e) {
      if (mounted) Avisos.snack(context, Fallo.mensajeDe(e), error: true);
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final asincrono = ref.watch(presupuestoProvider(widget.presupuestoId));
    final p = asincrono.value;
    if (p != null && !_iniciado) {
      _iniciado = true;
      _nombre.text = p.clienteNombre;
    }
    // La borraron, o no es de quien la abre: no hay nada que firmar.
    if (p == null && !_iniciado && !asincrono.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Firma del cliente')),
        body: const EstadoVacio(icono: Iconos.sinResultados, titulo: 'Esta cotización ya no está disponible'),
      );
    }
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Firma del cliente'),
        actions: [
          IconButton(
            tooltip: 'Borrar y volver a firmar',
            onPressed: _trazos.isEmpty ? null : () => setState(_trazos.clear),
            icon: const Icon(Iconos.reintentar),
          ),
        ],
      ),
      body: FondoApp(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                // Sin desplazamiento: así los trazos de la firma no mueven la pantalla.
                physics: const NeverScrollableScrollPhysics(),
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 20)),
                children: [
                  if (p != null)
                    // Resumen de lo que se firma: el total en grande.
                    Encabezado(
                      titulo: Dinero.formatear(p.totalCentavos),
                      subtitulo:
                          'Acepto la cotización ${p.folio} por ${Dinero.formatear(p.totalCentavos)} '
                          'con las medidas, materiales y condiciones descritas.',
                    ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _nombre,
                    inputFormatters: hasta(150),
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Nombre de quien firma'),
                  ),
                  const SizedBox(height: 18),
                  const TituloSeccion('Firma aquí'),
                  const SizedBox(height: 8),
                  AspectRatio(
                    aspectRatio: 2.4,
                    child: LayoutBuilder(
                      builder: (context, caja) {
                        _lienzo = caja.biggest;
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(AppTheme.radioGrande),
                          child: DecoratedBox(
                            // Papel blanco también de noche: así queda en el PDF.
                            decoration: BoxDecoration(
                              color: AppPalette.blanco,
                              border: Border.all(color: Showroom.of(context).marcado),
                              borderRadius: BorderRadius.circular(AppTheme.radioGrande),
                            ),
                            child: GestureDetector(
                              key: const Key('firma_lienzo'),
                              onPanStart: (d) => setState(() => _trazos.add([d.localPosition])),
                              onPanUpdate: (d) => setState(() => _trazos.last.add(d.localPosition)),
                              child: CustomPaint(
                                painter: _FirmaPainter(List.of(_trazos.map(List.of))),
                                child: _vacia
                                    ? Center(
                                        child: Text(
                                          'Firma con el dedo',
                                          style: t.bodyLarge?.copyWith(color: Colors.black38),
                                        ),
                                      )
                                    : const SizedBox.expand(),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(
                    key: const Key('firma_guardar'),
                    texto: 'Guardar firma',
                    icono: Iconos.listo,
                    cargando: _guardando,
                    onPressed: _guardar,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FirmaPainter extends CustomPainter {
  _FirmaPainter(this.trazos);
  final List<List<Offset>> trazos;

  static void dibujar(Canvas canvas, List<List<Offset>> trazos, Color color) {
    final pincel = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final t in trazos) {
      if (t.length < 2) continue;
      final camino = Path()..moveTo(t.first.dx, t.first.dy);
      // Curvas suaves entre puntos medios.
      for (var i = 1; i < t.length - 1; i++) {
        final medio = Offset((t[i].dx + t[i + 1].dx) / 2, (t[i].dy + t[i + 1].dy) / 2);
        camino.quadraticBezierTo(t[i].dx, t[i].dy, medio.dx, medio.dy);
      }
      camino.lineTo(t.last.dx, t.last.dy);
      canvas.drawPath(camino, pincel);
    }
  }

  @override
  void paint(Canvas canvas, Size size) => dibujar(canvas, trazos, AppPalette.tintaDia);

  @override
  bool shouldRepaint(_FirmaPainter old) => true;
}

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/prisma.dart';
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
    _FirmaPainter.dibujar(canvas, _trazos, const Color(0xFF0B2447));
    final img = await grabador
        .endRecording()
        .toImage((_lienzo.width * escala).ceil(), (_lienzo.height * escala).ceil());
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
    try {
      final png = await _png();
      await ref.read(firmaRepositorioProvider).guardar(widget.presupuestoId, _nombre.text, png);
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
    final p = ref.watch(presupuestoProvider(widget.presupuestoId)).value;
    if (p != null && !_iniciado) {
      _iniciado = true;
      _nombre.text = p.clienteNombre;
    }
    final t = Theme.of(context).textTheme;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Firma del cliente'),
        actions: [
          IconButton(
            tooltip: 'Borrar y volver a firmar',
            onPressed: _trazos.isEmpty ? null : () => setState(_trazos.clear),
            icon: const Icon(Icons.cleaning_services_rounded),
          ),
        ],
      ),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                // Sin desplazamiento: así los trazos de la firma no mueven la pantalla.
                physics: const NeverScrollableScrollPhysics(),
                padding: Espacios.lista(context, const EdgeInsets.all(16)),
                children: [
                if (p != null)
                  // Resumen de lo que se firma: folio y total grandes.
                  GlassCard(
                    degradado: CristalTheme.of(context).encabezado,
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Cotización ${p.folio}',
                          style: t.labelLarge?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                      const SizedBox(height: 4),
                      Text(Dinero.formatear(p.totalCentavos),
                          style: t.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      const LineaPrisma(ancho: 30),
                      const SizedBox(height: 8),
                      Text(
                        'Acepto la cotización ${p.folio} por ${Dinero.formatear(p.totalCentavos)} '
                        'con las medidas, materiales y condiciones descritas.',
                        style: t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
                      ),
                    ]),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nombre de quien firma'),
                ),
                const SizedBox(height: 12),
                Row(children: [
                  const LineaPrisma(ancho: 3, alto: 14, vertical: true),
                  const SizedBox(width: 8),
                  Text('FIRMA AQUÍ', style: t.labelMedium?.copyWith(letterSpacing: 1.1)),
                ]),
                const SizedBox(height: 8),
                AspectRatio(
                  aspectRatio: 2.4,
                  child: LayoutBuilder(builder: (context, caja) {
                    _lienzo = caja.biggest;
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: prismaColores.first.withValues(alpha: 0.7), width: 1.5),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: prismaColores.first.withValues(alpha: 0.25), blurRadius: 18)],
                        ),
                        child: GestureDetector(
                          key: const Key('firma_lienzo'),
                          onPanStart: (d) => setState(() => _trazos.add([d.localPosition])),
                          onPanUpdate: (d) => setState(() => _trazos.last.add(d.localPosition)),
                          child: CustomPaint(
                            painter: _FirmaPainter(List.of(_trazos.map(List.of))),
                            child: _vacia
                                ? Center(
                                    child: Text('Firma con el dedo',
                                        style: t.bodyLarge?.copyWith(color: Colors.black38)),
                                  )
                                : const SizedBox.expand(),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  key: const Key('firma_guardar'),
                  texto: 'Guardar firma',
                  icono: Icons.draw_rounded,
                  cargando: _guardando,
                  onPressed: _guardar,
                ),
              ]),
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
  void paint(Canvas canvas, Size size) => dibujar(canvas, trazos, const Color(0xFF0B2447));

  @override
  bool shouldRepaint(_FirmaPainter old) => true;
}

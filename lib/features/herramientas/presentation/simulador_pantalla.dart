import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/theme/iconos.dart';
import '../../catalogo/presentation/muestra_vidrio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/primary_button.dart';
import 'foto_herramienta.dart';

/// Acabados que se pueden simular sobre la foto.
enum AcabadoSimulado {
  esmerilado('Esmerilado', Iconos.esmerilado),
  polarizado('Polarizado', Iconos.luna),
  espejo('Espejo', Iconos.hoja),
  templado('Templado claro', Iconos.ventana),
  bronce('Reflecta bronce', Iconos.sol);

  const AcabadoSimulado(this.etiqueta, this.icono);
  final String etiqueta;
  final IconData icono;
}

/// Color del marco de aluminio que se dibuja alrededor del vidrio.
enum MarcoAluminio {
  ninguno('Sin marco', null),
  natural('Natural', Color(0xFFB8BEC6)),
  negro('Negro', Color(0xFF26292E)),
  blanco('Blanco', Color(0xFFF2F3F5)),
  champagne('Champagne', Color(0xFFC9B48A));

  const MarcoAluminio(this.etiqueta, this.color);
  final String etiqueta;
  final Color? color;
}

/// Simulador visual: sobre la foto del cliente se marcan las 4 esquinas del
/// vidrio y se ve cómo quedaría con cada acabado. La imagen resultante se
/// puede mandar al cliente por WhatsApp.
class SimuladorPantalla extends StatefulWidget {
  const SimuladorPantalla({super.key});

  @override
  State<SimuladorPantalla> createState() => _SimuladorPantallaState();
}

class _SimuladorPantallaState extends State<SimuladorPantalla> {
  final _captura = GlobalKey();
  FotoHerramienta? _foto;

  /// Esquinas del vidrio en proporción de la foto (0..1), en orden:
  /// arriba-izquierda, arriba-derecha, abajo-derecha, abajo-izquierda.
  List<Offset> _esquinas = const [Offset(0.2, 0.2), Offset(0.8, 0.2), Offset(0.8, 0.8), Offset(0.2, 0.8)];
  AcabadoSimulado _acabado = AcabadoSimulado.esmerilado;
  MarcoAluminio _marco = MarcoAluminio.natural;
  double _intensidad = 0.8;
  bool _comparando = false;
  bool _compartiendo = false;

  Future<void> _elegir(ImageSource origen) async {
    final f = await FotoHerramienta.elegir(context, origen);
    if (!mounted || f == null) return;
    setState(() {
      _foto = f;
      _esquinas = const [Offset(0.2, 0.2), Offset(0.8, 0.2), Offset(0.8, 0.8), Offset(0.2, 0.8)];
    });
  }

  Future<void> _compartir() async {
    setState(() => _compartiendo = true);
    // Un cuadro para que desaparezcan las esquinas antes de capturar.
    await WidgetsBinding.instance.endOfFrame;
    try {
      final borde = _captura.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (borde == null) return;
      final img = await borde.toImage(pixelRatio: 2.5);
      final datos = await img.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      if (datos == null) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(datos.buffer.asUint8List(), name: 'simulacion_${_acabado.name}.png', mimeType: 'image/png'),
          ],
          text:
              'Así se vería con vidrio ${_acabado.etiqueta.toLowerCase()}'
              '${_marco.color == null ? '' : ' y aluminio ${_marco.etiqueta.toLowerCase()}'}.',
        ),
      );
    } catch (_) {
      if (mounted) Avisos.snack(context, 'No se pudo generar la imagen.', error: true);
    } finally {
      if (mounted) setState(() => _compartiendo = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulador visual'),
        actions: [
          if (_foto != null)
            IconButton(
              tooltip: 'Otra foto',
              onPressed: () => setState(() => _foto = null),
              icon: const Icon(Iconos.camara),
            ),
        ],
      ),
      body: FondoApp(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _foto == null ? _inicio() : _editor(),
          ),
        ),
      ),
    );
  }

  Widget _inicio() {
    final t = Theme.of(context).textTheme;
    return Center(
      key: const ValueKey('inicio'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            // El mismo vidrio con y sin el acabado: lo que hace el simulador.
            const Hoja(
              padding: EdgeInsets.fromLTRB(10, 14, 10, 16),
              child: Row(
                children: [
                  Expanded(child: _Ejemplo('Claro')),
                  Expanded(child: _Ejemplo('Esmerilado')),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('¿Cómo se vería?', style: t.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Toma una foto de la ventana, el cancel o el espacio del cliente, '
                    'marca las 4 esquinas del vidrio y prueba esmerilado, polarizado, '
                    'espejo, templado o reflecta, con el color de aluminio.',
                    style: t.bodyMedium?.copyWith(color: Showroom.of(context).tenue),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            BotonesFoto(alElegir: _elegir),
          ],
        ),
      ),
    );
  }

  Widget _editor() {
    final foto = _foto!;
    final t = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('editor'),
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, caja) {
              var w = caja.maxWidth - 32;
              var h = w / foto.proporcion;
              if (h > caja.maxHeight - 16) {
                h = caja.maxHeight - 16;
                w = h * foto.proporcion;
              }
              final tam = Size(w, h);
              final puntos = [for (final e in _esquinas) Offset(e.dx * w, e.dy * h)];
              return Center(
                child: GestureDetector(
                  // Mantener presionado fuera de las esquinas muestra la foto original.
                  onLongPressStart: (_) => setState(() => _comparando = true),
                  onLongPressEnd: (_) => setState(() => _comparando = false),
                  child: SizedBox(
                    width: w,
                    height: h,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        RepaintBoundary(
                          key: _captura,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: SizedBox.fromSize(
                              size: tam,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Image.memory(foto.bytes, fit: BoxFit.fill, gaplessPlayback: true),
                                  if (!_comparando) ...[
                                    ClipPath(
                                      clipper: _Cuadrilatero(puntos),
                                      child: _Efecto(
                                        acabado: _acabado,
                                        intensidad: _intensidad,
                                        foto: foto,
                                        puntos: puntos,
                                      ),
                                    ),
                                    if (_marco.color != null)
                                      CustomPaint(
                                        painter: _MarcoPainter(
                                          puntos,
                                          _marco.color!,
                                          grosor: (w / 70).clamp(4.0, 12.0),
                                        ),
                                      ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (!_compartiendo && !_comparando)
                          for (var i = 0; i < 4; i++)
                            Positioned(
                              left: puntos[i].dx - 22,
                              top: puntos[i].dy - 22,
                              child: GestureDetector(
                                key: Key('simulador_esquina_$i'),
                                onPanUpdate: (d) => setState(() {
                                  final n = List.of(_esquinas);
                                  n[i] = Offset(
                                    (n[i].dx + d.delta.dx / w).clamp(0.0, 1.0),
                                    (n[i].dy + d.delta.dy / h).clamp(0.0, 1.0),
                                  );
                                  _esquinas = n;
                                }),
                                child: const _Manija(),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Text(
            _comparando
                ? 'Foto original'
                : 'Arrastra las esquinas al borde del vidrio. Mantén presionada la foto para comparar.',
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ),
        _controles(),
      ],
    );
  }

  Widget _controles() {
    final t = Theme.of(context).textTheme;
    return Hoja(
      margen: const EdgeInsets.fromLTRB(12, 6, 12, 12),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final a in AcabadoSimulado.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('acabado_${a.name}'),
                      avatar: Icon(a.icono, size: 18),
                      label: Text(a.etiqueta),
                      selected: _acabado == a,
                      onSelected: (_) => setState(() => _acabado = a),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            children: [
              Text('Intensidad', style: t.titleSmall),
              Expanded(
                child: Slider(value: _intensidad, min: 0.2, max: 1, onChanged: (v) => setState(() => _intensidad = v)),
              ),
            ],
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final m in MarcoAluminio.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: m.color == null
                          ? const Icon(Iconos.bloquear, size: 16)
                          : CircleAvatar(backgroundColor: m.color, radius: 8),
                      label: Text(m.etiqueta),
                      selected: _marco == m,
                      onSelected: (_) => setState(() => _marco = m),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            key: const Key('simulador_compartir'),
            texto: 'Enviar al cliente',
            icono: Iconos.compartir,
            cargando: _compartiendo,
            onPressed: _compartir,
          ),
        ],
      ),
    );
  }
}

/// Ejemplo de la portada: una muestra de vidrio y su nombre.
class _Ejemplo extends StatelessWidget {
  const _Ejemplo(this.nombre);
  final String nombre;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 132,
        child: MuestraVidrio(
          material: MaterialCatalogo(
            id: 'ejemplo_$nombre',
            nombre: nombre,
            categoria: 'Vidrio',
            tipoVidrio: nombre,
            grosorMm: 6,
            precioCentavos: 0,
            activo: true,
            actualizadoEn: DateTime(2026),
          ),
          hero: false,
          parte: 0.86,
        ),
      ),
      const SizedBox(height: 10),
      Text(nombre, style: Theme.of(context).textTheme.titleSmall),
    ],
  );
}

/// Recorta al cuadrilátero de las 4 esquinas.
class _Cuadrilatero extends CustomClipper<Path> {
  _Cuadrilatero(this.p);
  final List<Offset> p;

  @override
  Path getClip(Size size) => Path()..addPolygon(p, true);

  @override
  bool shouldReclip(_Cuadrilatero old) => old.p != p;
}

/// Efecto del acabado dentro del vidrio.
class _Efecto extends StatelessWidget {
  const _Efecto({required this.acabado, required this.intensidad, required this.foto, required this.puntos});

  final AcabadoSimulado acabado;
  final double intensidad;
  final FotoHerramienta foto;
  final List<Offset> puntos;

  @override
  Widget build(BuildContext context) {
    final i = intensidad;
    // Brillo diagonal que da sensación de vidrio en todos los acabados.
    final brillo = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.28 * i),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.12 * i),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0.2, 0.35, 0.5, 0.62, 0.75],
        ),
      ),
    );
    return switch (acabado) {
      AcabadoSimulado.esmerilado => Stack(
        fit: StackFit.expand,
        children: [
          BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 14 * i, sigmaY: 14 * i),
            child: ColoredBox(color: Colors.white.withValues(alpha: 0.30 * i + 0.1)),
          ),
          brillo,
        ],
      ),
      AcabadoSimulado.polarizado => Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: const Color(0xFF0E1A22).withValues(alpha: 0.35 + 0.5 * i)),
          brillo,
        ],
      ),
      AcabadoSimulado.espejo => Stack(
        fit: StackFit.expand,
        children: [
          // Reflejo invertido de la propia foto, desenfocado, bajo un baño plateado.
          Transform.flip(
            flipX: true,
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
              child: Image.memory(foto.bytes, fit: BoxFit.fill, gaplessPlayback: true),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFFF4F7FA).withValues(alpha: 0.55 + 0.35 * i),
                  const Color(0xFFA9B4BF).withValues(alpha: 0.5 + 0.35 * i),
                  const Color(0xFFE9EEF2).withValues(alpha: 0.55 + 0.35 * i),
                ],
              ),
            ),
          ),
          brillo,
        ],
      ),
      AcabadoSimulado.templado => Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: const Color(0xFFBFEFFF).withValues(alpha: 0.10 + 0.15 * i)),
          brillo,
          brillo,
        ],
      ),
      AcabadoSimulado.bronce => Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: const Color(0xFF7A5634).withValues(alpha: 0.3 + 0.4 * i)),
          brillo,
        ],
      ),
    };
  }
}

/// Marco de aluminio sobre el contorno del vidrio.
class _MarcoPainter extends CustomPainter {
  _MarcoPainter(this.p, this.color, {required this.grosor});
  final List<Offset> p;
  final Color color;
  final double grosor;

  @override
  void paint(Canvas canvas, Size size) {
    final camino = Path()..addPolygon(p, true);
    canvas
      ..drawPath(
        camino,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor + 2
          ..color = Colors.black.withValues(alpha: 0.25)
          ..strokeJoin = StrokeJoin.miter,
      )
      ..drawPath(
        camino,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = grosor
          ..color = color
          ..strokeJoin = StrokeJoin.miter,
      )
      ..drawPath(
        camino,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.45),
      );
  }

  @override
  bool shouldRepaint(_MarcoPainter old) => old.p != p || old.color != color || old.grosor != grosor;
}

/// Manija de cada esquina: un punto blanco con el color del vidrio (área
/// táctil de 44 px).
class _Manija extends StatelessWidget {
  const _Manija();

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: k.vidrio,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
        ),
      ),
    );
  }
}

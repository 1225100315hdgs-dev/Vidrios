import 'dart:math';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utilidades/dinero.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/avance.dart';
import '../../presupuestos/presentation/medida_visual.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/primary_button.dart';
import '../domain/medicion_foto.dart';
import 'foto_herramienta.dart';

/// Medición con la cámara ("realidad aumentada" simulada): se toma una foto
/// con un objeto de tamaño conocido pegado a la pared o al marco, se marca
/// ese objeto y luego el ancho y el alto del hueco. La app calcula los
/// centímetros. Es una medida aproximada para cotizar rápido; la medida
/// final para cortar se toma con flexómetro.
class MedirFotoPantalla extends StatefulWidget {
  const MedirFotoPantalla({super.key});

  @override
  State<MedirFotoPantalla> createState() => _MedirFotoPantallaState();
}

class _MedirFotoPantallaState extends State<MedirFotoPantalla> {
  Referencia _referencia = Referencia.hojaCartaLarga;
  final _personalizada = TextEditingController();
  FotoHerramienta? _foto;

  /// Puntos marcados en coordenadas de la imagen mostrada:
  /// 0-1 referencia, 2-3 ancho, 4-5 alto.
  final List<Point<double>> _puntos = [];
  final List<Medicion> _guardadas = [];

  static const _pasos = [
    'referencia: primer extremo',
    'referencia: segundo extremo',
    'ancho: lado izquierdo',
    'ancho: lado derecho',
    'alto: parte de arriba',
    'alto: parte de abajo',
  ];

  @override
  void dispose() {
    _personalizada.dispose();
    super.dispose();
  }

  Medicion? get _medicion => _puntos.length < 6
      ? null
      : MedicionFoto.medir(
          referencia: _referencia,
          refA: _puntos[0],
          refB: _puntos[1],
          anchoA: _puntos[2],
          anchoB: _puntos[3],
          altoA: _puntos[4],
          altoB: _puntos[5],
        );

  Future<void> _elegirFoto(ImageSource origen) async {
    final f = await FotoHerramienta.elegir(context, origen);
    if (!mounted || f == null) return;
    setState(() {
      _foto = f;
      _puntos.clear();
    });
  }

  void _usarPersonalizada(String v) {
    final cm = Numero.desdeTexto(v);
    if (cm != null && cm > 0) setState(() => _referencia = Referencia.personalizada(cm));
  }

  /// Guarda la medida y deja marcada la referencia para medir otro hueco
  /// en la misma foto.
  void _guardarYOtra(Medicion m) {
    setState(() {
      _guardadas.add(m);
      _puntos.removeRange(2, _puntos.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medir con foto'),
        actions: [
          if (_foto != null && _puntos.isNotEmpty)
            IconButton(
              key: const Key('medir_deshacer'),
              tooltip: 'Deshacer el último punto',
              onPressed: () => setState(() => _puntos.removeLast()),
              icon: const Icon(Iconos.deshacer),
            ),
          if (_foto != null)
            IconButton(
              tooltip: 'Otra foto',
              onPressed: () => setState(() {
                _foto = null;
                _puntos.clear();
              }),
              icon: const Icon(Iconos.camara),
            ),
        ],
      ),
      body: FondoApp(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _foto == null ? _guia() : _medir(),
          ),
        ),
      ),
    );
  }

  // ------------------------------- Paso 1 ---------------------------------
  Widget _guia() {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    Widget consejo(int n, String titulo, String texto) => Padding(
      padding: EdgeInsets.only(top: n == 1 ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 26,
            child: Text('$n', style: t.titleSmall?.copyWith(color: k.vidrio)),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: t.titleSmall),
                Text(texto, style: t.bodySmall?.copyWith(color: k.tenue)),
              ],
            ),
          ),
        ],
      ),
    );
    return Center(
      key: const ValueKey('guia'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 20)),
          children: [
            const _EjemploMedir(),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Mide el hueco sin cinta', style: t.headlineMedium),
                  const SizedBox(height: 3),
                  Text(
                    'Medidas aproximadas usando un objeto de referencia.',
                    style: t.bodyMedium?.copyWith(color: k.tenue),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            BotonesFoto(alElegir: _elegirFoto),
            if (_guardadas.isNotEmpty) ...[const SizedBox(height: 26), _listaGuardadas()],
            const SizedBox(height: 28),
            Seccion(
              titulo: 'Objeto de referencia',
              enHoja: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final r in Referencia.comunes)
                        ChoiceChip(
                          label: Text(r.nombre),
                          selected: _referencia.nombre == r.nombre,
                          onSelected: (_) => setState(() => _referencia = r),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _personalizada,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Otro objeto: largo en cm',
                      helperText: 'Por ejemplo, un azulejo de 30 cm.',
                    ),
                    onChanged: _usarPersonalizada,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Entre más grande la referencia, más precisa la medida. '
                    'Con hoja carta el error suele ser menor que con tarjeta.',
                    style: t.bodySmall?.copyWith(color: k.tenue),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            Seccion(
              titulo: 'Cómo tomar la foto',
              enHoja: true,
              child: Column(
                children: [
                  consejo(
                    1,
                    'Pon la referencia',
                    'Pega una hoja carta o una tarjeta en la pared o en el marco, en el mismo plano que el hueco.',
                  ),
                  consejo(
                    2,
                    'Párate de frente',
                    'Celular derecho, a la altura del centro del hueco. Si la foto sale chueca, la medida falla.',
                  ),
                  consejo(3, 'Que se vea todo', 'Deja ver el hueco completo con un poco de margen alrededor.'),
                  consejo(
                    4,
                    'Marca 6 puntos',
                    'Primero los extremos de la referencia, luego el ancho y el alto. Pellizca para hacer zoom.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------- Paso 2 ---------------------------------
  Widget _medir() {
    final foto = _foto!;
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final m = _medicion;
    final paso = _puntos.length < 6 ? _pasos[_puntos.length] : null;
    return Column(
      key: const ValueKey('medir'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Avance(valor: _puntos.length / 6),
              const SizedBox(height: 10),
              Text(
                paso == null
                    ? 'Listo. Puedes mover la foto para revisar los puntos.'
                    : 'Toca: $paso'
                          '${_puntos.length < 2 ? ' (${_referencia.indicacion})' : ''}',
                key: const Key('medir_instruccion'),
                style: t.titleMedium,
              ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, caja) {
              // La foto se ajusta al espacio; los puntos se guardan en esta escala.
              var w = caja.maxWidth - 32;
              var h = w / foto.proporcion;
              if (h > caja.maxHeight - 16) {
                h = caja.maxHeight - 16;
                w = h * foto.proporcion;
              }
              return Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: InteractiveViewer(
                    maxScale: 6,
                    child: GestureDetector(
                      onTapUp: _puntos.length >= 6
                          ? null
                          : (d) => setState(() => _puntos.add(Point(d.localPosition.dx, d.localPosition.dy))),
                      child: SizedBox(
                        width: w,
                        height: h,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(foto.bytes, fit: BoxFit.fill, gaplessPlayback: true),
                            CustomPaint(
                              painter: _PuntosPainter(
                                puntos: List.of(_puntos),
                                // Referencia, ancho y alto: se distinguen sobre cualquier foto.
                                colores: const [Color(0xFFFFC940), Color(0xFF6FF0C4), Color(0xFF8CC8FF)],
                                contorno: const Color(0xFF0B1411),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        if (_puntos.length == 6)
          ConstrainedBox(
            // El resultado nunca tapa toda la foto; si crece, se desplaza.
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
            child: SingleChildScrollView(
              padding: Espacios.lista(context, const EdgeInsets.all(16)),
              child: m == null
                  ? Nota(
                      'La referencia quedó muy pequeña en la foto. Acércate o usa '
                      'una referencia más grande, y vuelve a marcar.',
                      tono: k.peligro,
                      icono: Iconos.acercar,
                    )
                  : _resultado(m),
            ),
          ),
      ],
    );
  }

  Widget _resultado(Medicion m) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final impreciso = m.margenPct > 5;
    final todas = [..._guardadas, m];
    return Hoja(
      key: const Key('medir_resultado'),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Medida aproximada, con margen de ${m.margenPct.toStringAsFixed(0)} %',
            style: t.bodySmall?.copyWith(color: k.tenue),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('${m.texto} cm', style: t.displaySmall),
          ),
          if (impreciso)
            Nota(
              'Margen alto: haz zoom para marcar con más precisión o usa una hoja carta.',
              tono: k.advertencia,
              icono: Iconos.acercar,
              margen: const EdgeInsets.only(top: 10),
            ),
          const SizedBox(height: 16),
          PrimaryButton(
            key: const Key('medir_cotizar'),
            texto: todas.length == 1 ? 'Cotizar con esta medida' : 'Cotizar con ${todas.length} medidas',
            icono: Iconos.cotizacion,
            onPressed: () => context.push(Rutas.presupuestoNuevoConMedidas(todas.map((e) => e.parametro).join(','))),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  key: const Key('medir_otra'),
                  onPressed: () => _guardarYOtra(m),
                  icon: const Icon(Iconos.mas),
                  label: const Text('Medir otro hueco'),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: todas.map((e) => '${e.texto} cm').join('\n')));
                    if (mounted) Avisos.snack(context, 'Medidas copiadas.');
                  },
                  icon: const Icon(Iconos.copiar),
                  label: const Text('Copiar'),
                ),
              ),
            ],
          ),
          if (_guardadas.isNotEmpty) _listaGuardadas(),
        ],
      ),
    );
  }

  Widget _listaGuardadas() {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text('Medidas guardadas', style: t.titleMedium),
        for (var i = 0; i < _guardadas.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text('${i + 1}', style: t.titleMedium),
            title: Text('${_guardadas[i].texto} cm'),
            trailing: IconButton(
              tooltip: 'Quitar',
              icon: const Icon(Iconos.borrar),
              onPressed: () => setState(() => _guardadas.removeAt(i)),
            ),
          ),
        if (_foto == null)
          PrimaryButton(
            texto: 'Cotizar con ${_guardadas.length} medida(s)',
            icono: Iconos.cotizacion,
            onPressed: () =>
                context.push(Rutas.presupuestoNuevoConMedidas(_guardadas.map((e) => e.parametro).join(','))),
          ),
      ],
    );
  }
}

/// Qué hace la herramienta, en un dibujo: el hueco con sus cotas y la hoja
/// carta pegada a un lado.
class _EjemploMedir extends StatelessWidget {
  const _EjemploMedir();

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    return Hoja(
      padding: EdgeInsets.zero,
      child: SizedBox(
        height: 216,
        child: LayoutBuilder(
          builder: (_, caja) {
            final r = Rect.fromLTWH(caja.maxWidth * 0.40, 46, caja.maxWidth * 0.48, caja.maxHeight - 76);
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _PintorHueco(r, marco: k.tinta, vidrio: k.vidrio.withValues(alpha: 0.18)),
                    foregroundPainter: PintorCotas(r, k.tenue),
                  ),
                ),
                // La hoja carta: 21.6 × 27.9 cm.
                Positioned(
                  left: caja.maxWidth * 0.10,
                  bottom: 30,
                  child: Container(
                    width: 46,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(3),
                      border: Border.all(color: k.marcado),
                    ),
                    child: Text('Carta', style: t.labelSmall?.copyWith(color: const Color(0xFF0C211B))),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Una ventana corrediza vista de frente.
class _PintorHueco extends CustomPainter {
  const _PintorHueco(this.r, {required this.marco, required this.vidrio});
  final Rect r;
  final Color marco;
  final Color vidrio;

  @override
  void paint(Canvas canvas, Size size) {
    final linea = Paint()
      ..color = marco
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas
      ..drawRect(r, Paint()..color = vidrio)
      ..drawRRect(RRect.fromRectAndRadius(r.deflate(2), const Radius.circular(2)), linea)
      ..drawLine(r.topCenter, r.bottomCenter, linea);
  }

  @override
  bool shouldRepaint(_PintorHueco o) => o.r != r || o.marco != marco || o.vidrio != vidrio;
}

/// Dibuja los puntos y las líneas de la referencia, el ancho y el alto.
class _PuntosPainter extends CustomPainter {
  _PuntosPainter({required this.puntos, required this.colores, required this.contorno});

  final List<Point<double>> puntos;
  final List<Color> colores;
  final Color contorno;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < puntos.length; i++) {
      final color = colores[(i ~/ 2).clamp(0, colores.length - 1)];
      final p = Offset(puntos[i].x, puntos[i].y);
      if (i.isOdd) {
        final a = Offset(puntos[i - 1].x, puntos[i - 1].y);
        canvas
          ..drawLine(
            a,
            p,
            Paint()
              ..color = contorno
              ..strokeWidth = 5
              ..strokeCap = StrokeCap.round,
          )
          ..drawLine(
            a,
            p,
            Paint()
              ..color = color
              ..strokeWidth = 2.5
              ..strokeCap = StrokeCap.round,
          );
      }
      canvas
        ..drawCircle(p, 10, Paint()..color = contorno)
        ..drawCircle(p, 6.5, Paint()..color = color)
        ..drawCircle(p, 1.8, Paint()..color = contorno);
    }
  }

  @override
  bool shouldRepaint(_PuntosPainter old) => old.puntos.length != puntos.length || old.colores != colores;
}

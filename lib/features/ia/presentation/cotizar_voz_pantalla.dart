import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/prisma.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/primary_button.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../../catalogo/domain/catalogo.dart';
import '../data/grabadora_voz.dart';
import '../data/servicio_ia.dart';
import '../domain/ia.dart';
import '../domain/voz.dart';
import 'vidrin_avatar.dart';

enum _Fase { listo, grabando, pensando, resultado }

/// "Cotiza con tu voz": se dicta la cotización ("Para Laura, tres ventanas
/// de uno veinte por uno cincuenta, claro de seis, con instalación"), Vidrín
/// la entiende y la deja armada para revisar y mandar.
class CotizarVozPantalla extends ConsumerStatefulWidget {
  const CotizarVozPantalla({super.key});

  @override
  ConsumerState<CotizarVozPantalla> createState() => _CotizarVozState();
}

class _CotizarVozState extends ConsumerState<CotizarVozPantalla> {
  static const _maximo = Duration(seconds: 60);

  _Fase _fase = _Fase.listo;
  String? _error;
  CotizacionVoz? _resultado;
  final _niveles = List<double>.filled(24, 0.05, growable: true);
  Timer? _reloj;
  DateTime? _inicio;

  GrabadoraVoz get _grabadora => ref.read(grabadoraVozProvider);

  @override
  void dispose() {
    _reloj?.cancel();
    if (_fase == _Fase.grabando) _grabadora.cancelar().catchError((Object _) {});
    super.dispose();
  }

  Future<void> _empezar() async {
    final g = _grabadora;
    if (!g.disponible) {
      setState(() => _error = 'Dictar cotizaciones funciona en la app de Android.');
      return;
    }
    try {
      if (!await g.permiso()) {
        if (mounted) {
          setState(() => _error = 'Necesito el permiso del micrófono para escucharte. '
              'Puedes darlo en Ajustes del teléfono > Apps > Vidrín Cotiza > Permisos.');
        }
        return;
      }
      await g.iniciar();
    } on PlatformException catch (e) {
      if (mounted) setState(() => _error = 'No pude usar el micrófono (${e.message ?? e.code}).');
      return;
    } catch (_) {
      if (mounted) setState(() => _error = 'No pude usar el micrófono en este teléfono.');
      return;
    }
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    setState(() {
      _fase = _Fase.grabando;
      _error = null;
      _resultado = null;
      _inicio = DateTime.now();
    });
    _reloj = Timer.periodic(const Duration(milliseconds: 120), (_) async {
      final n = await g.nivel().catchError((Object _) => 0.0);
      if (!mounted || _fase != _Fase.grabando) return;
      setState(() {
        _niveles
          ..removeAt(0)
          ..add(math.max(0.05, n));
      });
      if (DateTime.now().difference(_inicio!) >= _maximo) _terminar();
    });
  }

  Future<void> _terminar() async {
    if (_fase != _Fase.grabando) return;
    _reloj?.cancel();
    HapticFeedback.lightImpact();
    setState(() => _fase = _Fase.pensando);
    try {
      final audio = await _grabadora.detener();
      if (audio == null) {
        if (mounted) {
          setState(() {
            _fase = _Fase.listo;
            _error = 'No alcancé a escucharte. Mantén el teléfono cerca y habla un poco más.';
          });
        }
        return;
      }
      final r = await ref.read(servicioIAProvider).cotizarPorVoz(audio);
      if (!mounted) return;
      setState(() {
        _resultado = r;
        _fase = r.vacia ? _Fase.listo : _Fase.resultado;
        if (r.vacia) {
          _error = 'No entendí medidas ni cliente. Intenta de nuevo, por ejemplo: '
              '"Para Laura, dos ventanas de un metro por uno veinte".';
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _fase = _Fase.listo;
          _error = ErroresIA.mensaje(e);
        });
      }
    }
  }

  void _armar(CotizacionVoz r, MaterialCatalogo? material) {
    context.pushReplacement(Rutas.presupuestoDictado(
      medidas: r.medidas.map((m) => m.parametro).join(','),
      nombre: r.cliente,
      telefono: r.telefono,
      material: material?.id,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final grabando = _fase == _Fase.grabando;
    final pensando = _fase == _Fase.pensando;
    final r = _resultado;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Cotiza con tu voz')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 8, 20, 20)),
                children: [
                  const SizedBox(height: 8),
                  Center(child: _Microfono(grabando: grabando, pensando: pensando)),
                  const SizedBox(height: 16),
                  SizedBox(height: 44, child: grabando ? _Ondas(_niveles) : null),
                  const SizedBox(height: 8),
                  Text(
                    switch (_fase) {
                      _Fase.grabando => 'Te escucho… toca para terminar',
                      _Fase.pensando => 'Vidrín está armando la cotización…',
                      _Fase.resultado => 'Esto entendí',
                      _Fase.listo => 'Toca el micrófono y dicta la cotización',
                    },
                    textAlign: TextAlign.center,
                    style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
                  ),
                  const SizedBox(height: 8),
                  const Center(child: LineaPrisma(ancho: 36)),
                  const SizedBox(height: 8),
                  if (_fase == _Fase.listo && r == null)
                    Text(
                      'Ejemplo: "Para Laura Méndez, tres ventanas de uno veinte por uno '
                      'cincuenta, claro de seis, con instalación".',
                      textAlign: TextAlign.center,
                      style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                    ),
                  const SizedBox(height: 20),
                  if (!pensando && _fase != _Fase.resultado)
                    PrimaryButton(
                      key: const Key('voz_grabar'),
                      texto: grabando ? 'Terminar' : 'Empezar a dictar',
                      icono: grabando ? Icons.stop_rounded : Icons.mic_rounded,
                      onPressed: grabando ? _terminar : _empezar,
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    GlassCard(
                      child: Row(children: [
                        Icon(Icons.info_outline_rounded, color: CristalTheme.of(context).advertencia.contenido),
                        const SizedBox(width: 10),
                        Expanded(child: Text(_error!)),
                      ]),
                    ),
                  ],
                  if (_fase == _Fase.resultado && r != null) ...[
                    _Resultado(r, alArmar: _armar),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _fase = _Fase.listo;
                        _resultado = null;
                      }),
                      icon: const Icon(Icons.mic_rounded),
                      label: const Text('Dictar otra vez'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'El audio se manda a Gemini solo para entender la cotización y se borra '
                    'del teléfono. Revisa las medidas antes de cortar.',
                    textAlign: TextAlign.center,
                    style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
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

/// Vidrín dentro de aros que laten mientras escucha.
class _Microfono extends StatefulWidget {
  const _Microfono({required this.grabando, required this.pensando});
  final bool grabando;
  final bool pensando;

  @override
  State<_Microfono> createState() => _MicrofonoState();
}

class _MicrofonoState extends State<_Microfono> with SingleTickerProviderStateMixin {
  late final AnimationController _pulso =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  void _ajustar() {
    if (widget.grabando && AnimacionesContinuas.en(context)) {
      if (!_pulso.isAnimating) _pulso.repeat();
    } else {
      _pulso.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ajustar();
  }

  @override
  void didUpdateWidget(_Microfono old) {
    super.didUpdateWidget(old);
    _ajustar();
  }

  @override
  void dispose() {
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: 200,
      child: AnimatedBuilder(
        animation: _pulso,
        builder: (_, _) => Stack(alignment: Alignment.center, children: [
          for (final (i, base) in [(0, 200.0), (1, 150.0)])
            Container(
              width: base * (widget.grabando ? 0.92 + 0.08 * math.sin((_pulso.value + i * 0.3) * math.pi * 2) : 0.9),
              height: base * (widget.grabando ? 0.92 + 0.08 * math.sin((_pulso.value + i * 0.3) * math.pi * 2) : 0.9),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.primary.withValues(alpha: widget.grabando ? 0.08 + i * 0.05 : 0.05),
                border: Border.all(color: c.primary.withValues(alpha: widget.grabando ? 0.45 : 0.2)),
              ),
            ),
          VidrinAvatar(
            tamano: 96,
            estado: widget.pensando
                ? EstadoVidrin.pensando
                : (widget.grabando ? EstadoVidrin.hablando : EstadoVidrin.reposo),
          ),
        ]),
      ),
    );
  }
}

/// Barritas de la voz (se mueven con lo fuerte que se habla).
class _Ondas extends StatelessWidget {
  const _Ondas(this.niveles);
  final List<double> niveles;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (final n in niveles)
        AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          width: 5,
          height: 6 + 38 * n,
          decoration: BoxDecoration(
            color: Color.lerp(c.primary, c.tertiary, n),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
    ]);
  }
}

/// Lo que entendió Vidrín, con el vidrio buscado en el catálogo.
class _Resultado extends ConsumerWidget {
  const _Resultado(this.r, {required this.alArmar});
  final CotizacionVoz r;
  final void Function(CotizacionVoz r, MaterialCatalogo? material) alArmar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final vidrios = (ref.watch(materialesActivosProvider).value ?? const <MaterialCatalogo>[])
        .where((m) => m.esVidrio)
        .toList();
    final material = CotizacionVoz.buscarMaterial(r.material, vidrios);
    final dudosas = r.medidas.where((m) => m.dudosa).length;

    Widget fila(String etiqueta, String valor, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 96,
              child: Text(etiqueta, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
            ),
            Expanded(
              child: Text(valor,
                  textAlign: TextAlign.end,
                  style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: color)),
            ),
          ]),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (r.transcripcion.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Text('"${r.transcripcion}"',
              key: const Key('voz_transcripcion'),
              textAlign: TextAlign.center,
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.35)),
        ),
      GlassCard(
        key: const Key('voz_resultado'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          fila('Cliente', r.cliente.isEmpty ? 'Lo escribes después' : r.cliente),
          if (r.telefono.isNotEmpty) fila('Teléfono', r.telefono),
          for (final m in r.medidas)
            fila(
              m.piezas > 1 ? '${m.piezas} piezas' : '1 pieza',
              '${m.textoCm} cm${m.dudosa ? '  (revisar)' : ''}',
              color: m.dudosa ? k.advertencia.contenido : null,
            ),
          fila(
            'Vidrio',
            material?.nombre ??
                (r.material.isEmpty ? 'El último que usaste' : '"${r.material}" (elígelo al revisar)'),
            color: material == null && r.material.isNotEmpty ? k.advertencia.contenido : null,
          ),
          fila('Instalación', r.instalacion ? 'Sí, agrégala en costos extra' : 'No'),
          if (dudosas > 0) ...[
            const SizedBox(height: 6),
            Text(
              dudosas == 1
                  ? '1 medida no se oyó clara: revísala.'
                  : '$dudosas medidas no se oyeron claras: revísalas.',
              style: t.bodySmall?.copyWith(color: k.advertencia.contenido),
            ),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      PrimaryButton(
        key: const Key('voz_armar'),
        texto: r.medidas.isEmpty ? 'Armar cotización' : 'Armar cotización (${r.medidas.length})',
        icono: Icons.auto_awesome_rounded,
        onPressed: () => alArmar(r, material),
      ),
    ]);
  }
}

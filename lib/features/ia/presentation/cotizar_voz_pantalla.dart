import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback, PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/hoja.dart';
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
          setState(
            () => _error =
                'Necesito el permiso del micrófono para escucharte. '
                'Puedes darlo en Ajustes del teléfono > Apps > Vidrín Cotiza > Permisos.',
          );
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
          _error =
              'No entendí medidas ni cliente. Intenta de nuevo, por ejemplo: '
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
    context.pushReplacement(
      Rutas.presupuestoDictado(
        medidas: r.medidas.map((m) => m.parametro).join(','),
        nombre: r.cliente,
        telefono: r.telefono,
        material: material?.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = Showroom.of(context);
    final grabando = _fase == _Fase.grabando;
    final pensando = _fase == _Fase.pensando;
    final r = _resultado;

    return Scaffold(
      appBar: AppBar(title: const Text('Cotiza con tu voz')),
      body: FondoApp(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 8, 16, 20)),
                children: [
                  _Microfono(grabando: grabando, pensando: pensando, niveles: _niveles),
                  const SizedBox(height: 24),
                  Text(
                    switch (_fase) {
                      _Fase.grabando => 'Te escucho, toca para terminar',
                      _Fase.pensando => 'Vidrín está armando la cotización',
                      _Fase.resultado => 'Esto entendí',
                      _Fase.listo => 'Dicta la cotización',
                    },
                    textAlign: TextAlign.center,
                    style: t.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  if (_fase == _Fase.listo && r == null)
                    Text(
                      '"Para Laura Méndez, tres ventanas de uno veinte por uno '
                      'cincuenta, claro de seis, con instalación".',
                      textAlign: TextAlign.center,
                      style: t.bodyLarge?.copyWith(color: k.tenue),
                    ),
                  const SizedBox(height: 20),
                  if (!pensando && _fase != _Fase.resultado)
                    PrimaryButton(
                      key: const Key('voz_grabar'),
                      texto: grabando ? 'Terminar' : 'Empezar a dictar',
                      icono: grabando ? Iconos.detener : Iconos.microfono,
                      onPressed: grabando ? _terminar : _empezar,
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Nota(_error!, tono: k.advertencia, icono: Iconos.alerta),
                  ],
                  if (_fase == _Fase.resultado && r != null) ...[
                    _Resultado(r, alArmar: _armar),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => setState(() {
                        _fase = _Fase.listo;
                        _resultado = null;
                      }),
                      icon: const Icon(Iconos.microfono),
                      label: const Text('Dictar otra vez'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    'El audio se manda a Gemini solo para entender la cotización y se borra '
                    'del teléfono. Revisa las medidas antes de cortar.',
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

/// Vidrín escuchando: a sus lados, hojas de vidrio que suben y bajan con la
/// fuerza de la voz.
class _Microfono extends StatelessWidget {
  const _Microfono({required this.grabando, required this.pensando, required this.niveles});
  final bool grabando;
  final bool pensando;
  final List<double> niveles;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    return SizedBox(
      height: 220,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Row(
            children: [
              for (final (i, n) in niveles.indexed)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 110),
                    // Al centro queda libre para Vidrín.
                    height: 10 + (grabando ? 130 * n : 14.0 * (i.isEven ? 1 : 0.4)),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: grabando ? k.vidrio.withValues(alpha: 0.35 + 0.65 * n) : k.marcado,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
          Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: k.pagina,
                boxShadow: [BoxShadow(color: k.pagina, blurRadius: 26, spreadRadius: 14)],
              ),
              child: VidrinAvatar(
                tamano: 124,
                estado: pensando ? EstadoVidrin.pensando : (grabando ? EstadoVidrin.hablando : EstadoVidrin.reposo),
              ),
            ),
          ),
        ],
      ),
    );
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
    final k = Showroom.of(context);
    final vidrios = (ref.watch(materialesActivosProvider).value ?? const <MaterialCatalogo>[])
        .where((m) => m.esVidrio)
        .toList();
    final material = CotizacionVoz.buscarMaterial(r.material, vidrios);
    final dudosas = r.medidas.where((m) => m.dudosa).length;

    Widget fila(String etiqueta, String valor, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(etiqueta, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          ),
          Expanded(
            child: Text(
              valor,
              textAlign: TextAlign.end,
              style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: color),
            ),
          ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.transcripcion.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text('"${r.transcripcion}"', key: const Key('voz_transcripcion'), style: t.bodyLarge),
          ),
        Hoja(
          key: const Key('voz_resultado'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          key: const Key('voz_armar'),
          texto: r.medidas.isEmpty ? 'Armar cotización' : 'Armar cotización (${r.medidas.length})',
          icono: Iconos.ia,
          onPressed: () => alArmar(r, material),
        ),
      ],
    );
  }
}

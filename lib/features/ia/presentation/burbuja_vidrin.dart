import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/diseno.dart';
import '../../../core/preferencias/preferencias.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/comunes.dart';
import '../data/conversacion_vidrin.dart';
import 'asistente_ia_pantalla.dart';
import 'vidrin_avatar.dart';

/// Burbuja flotante de Vidrín sobre la app. Se arrastra a cualquier lado y
/// se pega a la orilla; al tocarla abre su ventana de chat. Mantener
/// presionado muestra opciones (ocultarlo, leer una hoja).
class BurbujaVidrin extends ConsumerStatefulWidget {
  const BurbujaVidrin({super.key, this.margenInferior = 96});

  /// Espacio que se deja abajo (barra de navegación).
  final double margenInferior;

  @override
  ConsumerState<BurbujaVidrin> createState() => _BurbujaVidrinState();
}

class _BurbujaVidrinState extends ConsumerState<BurbujaVidrin> {
  static const _tam = 56.0;
  static const _claveLado = 'vidrin_lado_derecho';
  static const _claveAltura = 'vidrin_altura';
  static const _claveSaludo = 'vidrin_saludo_visto';

  /// Lado (derecha/izquierda) y altura relativa (0 arriba, 1 abajo).
  late bool _derecha = ref.read(preferenciasProvider)?.getBool(_claveLado) ?? true;
  late double _altura = ref.read(preferenciasProvider)?.getDouble(_claveAltura) ?? 0.72;
  Offset? _arrastre;
  bool _saludo = false;
  Timer? _timerSaludo;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(preferenciasProvider);
    if (!(prefs?.getBool(_claveSaludo) ?? false)) {
      // La primera vez Vidrín se presenta unos segundos.
      _timerSaludo = Timer(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        setState(() => _saludo = true);
        prefs?.setBool(_claveSaludo, true);
        _timerSaludo = Timer(const Duration(seconds: 6), () {
          if (mounted) setState(() => _saludo = false);
        });
      });
    }
  }

  @override
  void dispose() {
    _timerSaludo?.cancel();
    super.dispose();
  }

  void _guardarPosicion() {
    final p = ref.read(preferenciasProvider);
    p?.setBool(_claveLado, _derecha);
    p?.setDouble(_claveAltura, _altura);
  }

  Future<void> _abrir() async {
    setState(() => _saludo = false);
    await abrirVentanaVidrin(context, desdeDerecha: _derecha, altura: _altura);
  }

  Future<void> _opciones() async {
    setState(() => _saludo = false);
    final accion = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(
            leading: VidrinAvatar(tamano: 40, flotar: false),
            title: Text('Vidrín'),
            subtitle: Text('Tu ayudante con inteligencia artificial'),
          ),
          ListTile(
            leading: const IconoTintado(Icons.chat_rounded),
            title: const Text('Hablar con Vidrín'),
            onTap: () => Navigator.pop(ctx, 'abrir'),
          ),
          ListTile(
            leading: const IconoTintado(Icons.document_scanner_rounded),
            title: const Text('Leer hoja de medidas'),
            onTap: () => Navigator.pop(ctx, 'hoja'),
          ),
          ListTile(
            leading: const IconoTintado(Icons.visibility_off_rounded),
            title: const Text('Ocultar a Vidrín'),
            subtitle: const Text('Vuelve a mostrarlo en Ajustes'),
            onTap: () => Navigator.pop(ctx, 'ocultar'),
          ),
        ]),
      ),
    );
    if (!mounted) return;
    switch (accion) {
      case 'abrir':
        await _abrir();
      case 'hoja':
        context.push(Rutas.leerHojaIA);
      case 'ocultar':
        await ref.read(vidrinVisibleProvider.notifier).cambiar(false);
        if (mounted) {
          Avisos.snack(context, 'Vidrín se ocultó. Actívalo en Ajustes › Vidrín.');
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(vidrinVisibleProvider)) return const SizedBox.shrink();
    final conv = ref.watch(conversacionVidrinProvider);
    final pendiente = conv.respondiendo;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;

    return LayoutBuilder(builder: (context, caja) {
      final relleno = MediaQuery.paddingOf(context);
      // Nunca sobre el título de la pantalla (barra superior de ~64 px).
      final arriba = relleno.top + 72;
      final abajo = caja.maxHeight - widget.margenInferior - _tam - relleno.bottom;
      final rango = (abajo - arriba).clamp(1.0, double.infinity);
      final y = arriba + _altura.clamp(0.0, 1.0) * rango;
      final xPegado = _derecha ? caja.maxWidth - _tam - 10 : 10.0;
      final pos = _arrastre ?? Offset(xPegado, y);

      return Stack(clipBehavior: Clip.none, children: [
        // Globo de saludo la primera vez.
        if (_saludo)
          Positioned(
            top: pos.dy - 6,
            left: _derecha ? null : pos.dx + _tam + 8,
            right: _derecha ? caja.maxWidth - pos.dx + 8 : null,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutBack,
              builder: (_, v, hijo) => Transform.scale(
                scale: v,
                alignment: _derecha ? Alignment.centerRight : Alignment.centerLeft,
                child: hijo,
              ),
              child: GestureDetector(
                onTap: _abrir,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 210),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [BoxShadow(blurRadius: 12, color: Colors.black26)],
                  ),
                  child: Text('¡Hola! Soy Vidrín 👋\nTócame si necesitas ayuda.',
                      style: t.bodyMedium),
                ),
              ),
            ),
          ),
        AnimatedPositioned(
          duration: _arrastre == null ? const Duration(milliseconds: 280) : Duration.zero,
          curve: Curves.easeOutBack,
          left: pos.dx,
          top: pos.dy,
          child: Semantics(
            button: true,
            label: 'Abrir a Vidrín, asistente de inteligencia artificial',
            child: GestureDetector(
              key: const Key('burbuja_vidrin'),
              onTap: _abrir,
              onLongPress: _opciones,
              onPanStart: (d) => setState(() {
                _saludo = false;
                _arrastre = pos;
              }),
              onPanUpdate: (d) => setState(() {
                final p = (_arrastre ?? pos) + d.delta;
                _arrastre = Offset(
                  p.dx.clamp(0.0, caja.maxWidth - _tam),
                  p.dy.clamp(arriba, abajo),
                );
              }),
              onPanEnd: (_) => setState(() {
                final p = _arrastre ?? pos;
                _derecha = p.dx + _tam / 2 > caja.maxWidth / 2;
                _altura = ((p.dy - arriba) / rango).clamp(0.0, 1.0);
                _arrastre = null;
                _guardarPosicion();
              }),
              child: Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: _tam,
                  height: _tam,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.surface.withValues(alpha: 0.65),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0288D1).withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                      child: Center(
                        child: VidrinAvatar(
                          tamano: _tam - 10,
                          estado: estadoDe(conv),
                        ),
                      ),
                    ),
                  ),
                ),
                // Punto ámbar cuando Vidrín está respondiendo.
                if (pendiente)
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: CristalTheme.of(context).accion.first,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ]);
    });
  }
}

/// Abre la ventana de Vidrín: un panel de cristal que crece desde la burbuja,
/// con su cara, su nombre y el chat.
Future<void> abrirVentanaVidrin(BuildContext context, {bool desdeDerecha = true, double altura = 0.7}) {
  final origen = Alignment(desdeDerecha ? 0.9 : -0.9, (altura * 2 - 1).clamp(-0.9, 0.9));
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cerrar a Vidrín',
    barrierColor: Colors.black.withValues(alpha: 0.28),
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (ctx, _, _) => const _VentanaVidrin(),
    transitionBuilder: (ctx, anim, _, hijo) {
      final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: ScaleTransition(scale: curva, alignment: origen, child: hijo),
      );
    },
  );
}

class _VentanaVidrin extends ConsumerWidget {
  const _VentanaVidrin();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conv = ref.watch(conversacionVidrinProvider);
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final tam = MediaQuery.sizeOf(context);
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    final estado = estadoDe(conv);
    final subtitulo = switch (estado) {
      EstadoVidrin.pensando => 'Pensando…',
      EstadoVidrin.hablando => 'Escribiendo…',
      EstadoVidrin.reposo => 'Tu ayudante de la vidriería',
    };

    return SafeArea(
      child: Align(
        alignment: tam.width >= 700 ? Alignment.bottomRight : Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 12, 12, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: Material(
            type: MaterialType.transparency,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: k.desenfoque, sigmaY: k.desenfoque),
                child: Container(
                  key: const Key('ventana_vidrin'),
                  width: tam.width >= 700 ? 420 : double.infinity,
                  height: (tam.height * 0.82).clamp(360.0, 720.0),
                  decoration: BoxDecoration(
                    color: c.surface.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: k.bordeVidrio, width: 1.2),
                  ),
                  child: Column(children: [
                    // Encabezado con el personaje.
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: k.encabezado),
                      ),
                      child: Row(children: [
                        VidrinAvatar(tamano: 54, estado: estado),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('Vidrín', style: t.titleLarge?.copyWith(color: sobre, fontWeight: FontWeight.w800)),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 200),
                              child: Text(subtitulo,
                                  key: ValueKey(subtitulo),
                                  style: t.bodySmall?.copyWith(color: sobre.withValues(alpha: 0.9))),
                            ),
                          ]),
                        ),
                        IconButton(
                          tooltip: 'Leer hoja de medidas',
                          color: sobre,
                          onPressed: () {
                            Navigator.pop(context);
                            context.push(Rutas.leerHojaIA);
                          },
                          icon: const Icon(Icons.document_scanner_rounded),
                        ),
                        PopupMenuButton<String>(
                          iconColor: sobre,
                          tooltip: 'Más',
                          onSelected: (v) {
                            if (v == 'nueva') {
                              ref.read(conversacionVidrinProvider.notifier).reiniciar();
                            } else if (v == 'ampliar') {
                              Navigator.pop(context);
                              context.push(Rutas.asistenteIA);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'nueva',
                              enabled: !conv.respondiendo && conv.mensajes.isNotEmpty,
                              child: const ListTile(
                                leading: const IconoTintado(Icons.add_comment_rounded),
                                title: Text('Nueva conversación'),
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'ampliar',
                              child: ListTile(
                                leading: const IconoTintado(Icons.open_in_full_rounded),
                                title: Text('Pantalla completa'),
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: 'Cerrar',
                          color: sobre,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ]),
                    ),
                    const Expanded(child: ChatVidrin(compacto: true)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/diseno.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../catalogo/data/catalogo_repositorio.dart';
import '../data/conversacion_vidrin.dart';
import '../data/servicio_ia.dart';
import '../domain/ia.dart';
import 'vidrin_avatar.dart';

/// Vidrín en pantalla completa (desde Herramientas o "Ampliar").
class AsistenteIAPantalla extends ConsumerStatefulWidget {
  const AsistenteIAPantalla({super.key, this.pregunta});

  /// Pregunta con la que se abre (opcional).
  final String? pregunta;

  @override
  ConsumerState<AsistenteIAPantalla> createState() => _AsistenteIAState();
}

class _AsistenteIAState extends ConsumerState<AsistenteIAPantalla> {
  @override
  void initState() {
    super.initState();
    final p = widget.pregunta;
    if (p != null && p.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(conversacionVidrinProvider.notifier).enviar(p));
    }
  }

  @override
  Widget build(BuildContext context) {
    final conv = ref.watch(conversacionVidrinProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Row(children: [
          VidrinAvatar(tamano: 36, estado: estadoDe(conv), flotar: false),
          const SizedBox(width: 10),
          const Text('Vidrín'),
        ]),
        actions: [
          IconButton(
            tooltip: 'Leer hoja de medidas',
            onPressed: () => context.push(Rutas.leerHojaIA),
            icon: const Icon(Icons.document_scanner_rounded),
          ),
          if (conv.mensajes.isNotEmpty)
            IconButton(
              tooltip: 'Nueva conversación',
              onPressed: conv.respondiendo
                  ? null
                  : () => ref.read(conversacionVidrinProvider.notifier).reiniciar(),
              icon: const Icon(Icons.add_comment_rounded),
            ),
        ],
      ),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: const ChatVidrin(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cara de Vidrín según lo que está pasando en la conversación.
EstadoVidrin estadoDe(ConversacionEstado c) => !c.respondiendo
    ? EstadoVidrin.reposo
    : (c.escribiendo ? EstadoVidrin.hablando : EstadoVidrin.pensando);

/// El chat con Vidrín: saludo con sugerencias, mensajes y caja de texto.
class ChatVidrin extends ConsumerStatefulWidget {
  const ChatVidrin({super.key, this.compacto = false});

  /// Versión para la ventana flotante (menos espacio).
  final bool compacto;

  @override
  ConsumerState<ChatVidrin> createState() => _ChatVidrinState();
}

class _ChatVidrinState extends ConsumerState<ChatVidrin> {
  final _texto = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _bajar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  void _enviar(String t) {
    if (t.trim().isEmpty) return;
    _texto.clear();
    ref.read(conversacionVidrinProvider.notifier).enviar(t);
  }

  @override
  Widget build(BuildContext context) {
    // Mantiene el catálogo cargado: Vidrín lo usa para estimar precios.
    ref.watch(materialesActivosProvider);
    ref.listen(conversacionVidrinProvider, (_, _) => _bajar());
    final conv = ref.watch(conversacionVidrinProvider);
    final nombre = ref.watch(sesionActualProvider).nombre ?? '';
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final usos = ref.read(servicioIAProvider).usosHoy;

    return Column(children: [
      Expanded(
        child: conv.mensajes.isEmpty
            ? ListView(
                padding: EdgeInsets.all(widget.compacto ? 12 : 16),
                children: [
                  _BurbujaVidrin(texto: PromptsIA.saludo(nombre), estado: EstadoVidrin.reposo),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.only(left: 40, bottom: 8, top: 4),
                    child: Text('PRUEBA CON',
                        style: t.labelSmall?.copyWith(color: c.onSurfaceVariant, letterSpacing: 1.1)),
                  ),
                  // Sugerencias en tarjetas de vidrio con su ícono de color.
                  for (final (i, s) in PromptsIA.sugerencias.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, left: 40),
                      child: GlassCard(
                        onTap: () => _enviar(s),
                        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                        child: Row(children: [
                          IconoTintado(
                            const [
                              Icons.lightbulb_rounded,
                              Icons.calculate_rounded,
                              Icons.chat_rounded,
                              Icons.tips_and_updates_rounded,
                            ][i % 4],
                            tamano: 34,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(s, style: t.bodyMedium)),
                          Icon(Icons.north_east_rounded, size: 18, color: c.onSurfaceVariant),
                        ]),
                      ),
                    ),
                ],
              )
            : ListView.builder(
                controller: _scroll,
                padding: EdgeInsets.fromLTRB(12, 8, 12, widget.compacto ? 4 : 8),
                itemCount: conv.mensajes.length,
                itemBuilder: (_, i) {
                  final m = conv.mensajes[i];
                  final ultimo = i == conv.mensajes.length - 1;
                  return m.deUsuario
                      ? _BurbujaUsuario(texto: m.texto)
                      : _BurbujaVidrin(
                          texto: m.texto,
                          error: m.error,
                          estado: ultimo ? estadoDe(conv) : EstadoVidrin.reposo,
                          animarAvatar: ultimo,
                          acciones: !(ultimo && conv.respondiendo) && !m.error && m.texto.isNotEmpty,
                        );
                },
              ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(10, 4, 10, widget.compacto ? 8 : 4),
        child: GlassCard(
          desenfocar: !widget.compacto,
          padding: const EdgeInsets.fromLTRB(14, 2, 4, 2),
          child: Row(children: [
            Expanded(
              child: TextField(
                key: const Key('ia_pregunta'),
                controller: _texto,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Escríbele a Vidrín…',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
                onSubmitted: _enviar,
              ),
            ),
            IconButton.filled(
              key: const Key('ia_enviar'),
              tooltip: 'Enviar',
              onPressed: conv.respondiendo ? null : () => _enviar(_texto.text),
              icon: const Icon(Icons.send_rounded),
            ),
          ]),
        ),
      ),
      if (!widget.compacto)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            'Vidrín puede equivocarse; revisa precios y medidas. Usos hoy: $usos de ${LimiteIA.porDia}.',
            style: t.labelSmall?.copyWith(color: c.onSurfaceVariant),
          ),
        ),
    ]);
  }
}

class _BurbujaUsuario extends StatelessWidget {
  const _BurbujaUsuario({required this.texto});
  final String texto;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);
    final sobre = c.brightness == Brightness.dark ? c.onSurface : c.onPrimary;
    return Align(
      alignment: Alignment.centerRight,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: k.encabezado),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SelectableText(texto,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: sobre)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Mensaje de Vidrín con su carita a un lado.
class _BurbujaVidrin extends StatelessWidget {
  const _BurbujaVidrin({
    required this.texto,
    required this.estado,
    this.error = false,
    this.animarAvatar = false,
    this.acciones = false,
  });

  final String texto;
  final EstadoVidrin estado;
  final bool error;
  final bool animarAvatar;
  final bool acciones;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        VidrinAvatar(tamano: 32, estado: estado, flotar: animarAvatar),
        const SizedBox(width: 6),
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
            child: GlassCard(
              radio: 18,
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 6),
                  child: texto.isEmpty
                      ? const _Puntos()
                      : SelectableText(
                          texto,
                          style: t.bodyLarge?.copyWith(color: error ? k.peligro.contenido : null),
                        ),
                ),
                if (acciones)
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    IconButton(
                      tooltip: 'Copiar',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: texto));
                        if (context.mounted) Avisos.snack(context, 'Copiado.');
                      },
                    ),
                    IconButton(
                      tooltip: 'Compartir',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.share_rounded, size: 18),
                      onPressed: () => SharePlus.instance.share(ShareParams(text: texto)),
                    ),
                  ]),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Tres puntos animados mientras Vidrín piensa.
class _Puntos extends StatefulWidget {
  const _Puntos();

  @override
  State<_Puntos> createState() => _PuntosState();
}

class _PuntosState extends State<_Puntos> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Semantics(
      label: 'Vidrín está pensando',
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(
                    alpha: 0.3 +
                        0.7 * (((_c.value * 3 - i) % 3) < 1 ? 1 - ((_c.value * 3 - i) % 3) : 0.0)),
              ),
            ),
        ]),
      ),
    );
  }
}

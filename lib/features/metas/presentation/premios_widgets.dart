import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/acentos.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/fachada.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../data/metas_provider.dart';
import '../domain/premios.dart';
import 'metas_widgets.dart';

/// Dibujo del premio: la casita con su pintura, Vidrín con su accesorio o el
/// trofeo en su ventana.
class PremioIcono extends StatelessWidget {
  const PremioIcono(this.premio, {super.key, this.tam = 56, this.bloqueado = false});
  final Premio premio;
  final double tam;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    if (premio.tipo == TipoPremio.color) {
      return CasaPintura(premio.acento!.pintura, tam: tam, bloqueada: bloqueado, elegida: !bloqueado);
    }
    final dibujo = premio.tipo == TipoPremio.vidrin
        ? VidrinAvatar(tamano: tam, flotar: false, accesorio: premio.accesorio)
        : VentanaMarca(
            tam: tam,
            encendida: !bloqueado,
            child: Icon(Icons.emoji_events_rounded, size: tam * 0.5),
          );
    if (!bloqueado) return dibujo;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0.22, child: dibujo),
        Icon(Icons.lock_rounded, size: tam * 0.4, color: c.onSurface),
      ],
    );
  }
}

/// Aplica el premio (color o accesorio). Los trofeos solo se guardan.
Future<void> usarPremio(WidgetRef ref, Premio p) async {
  if (p.acento != null) await ref.read(acentoProvider.notifier).cambiar(p.acento!);
  if (p.accesorio != null) await ref.read(accesorioVidrinProvider.notifier).cambiar(p.accesorio!);
}

/// Muestra el cofre; al tocarlo se abre, se guarda el premio y sale confeti.
Future<void> abrirCofre(BuildContext context, WidgetRef ref, Premio p) => showDialog<void>(
  context: context,
  builder: (_) => _DialogoCofre(
    premio: p,
    alAbrir: () {
      ref.read(premiosAbiertosProvider.notifier).abrir(p.id);
      lanzarConfeti(context);
    },
    alUsar: () => usarPremio(ref, p),
  ),
);

class _DialogoCofre extends StatefulWidget {
  const _DialogoCofre({required this.premio, required this.alAbrir, required this.alUsar});
  final Premio premio;
  final VoidCallback alAbrir;
  final Future<void> Function() alUsar;

  @override
  State<_DialogoCofre> createState() => _DialogoCofreState();
}

class _DialogoCofreState extends State<_DialogoCofre> with SingleTickerProviderStateMixin {
  bool _abierto = false;
  late final AnimationController _vaiven = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AnimacionesContinuas.en(context) && !_abierto && !_vaiven.isAnimating) _vaiven.repeat();
  }

  @override
  void dispose() {
    _vaiven.dispose();
    super.dispose();
  }

  void _abrir() {
    HapticFeedback.mediumImpact();
    _vaiven.stop();
    setState(() => _abierto = true);
    widget.alAbrir();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final p = widget.premio;
    final usable = p.tipo != TipoPremio.trofeo;

    final cerrado = Column(
      key: const ValueKey('cerrado'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('¡Ganaste un premio!', style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          'Toca el regalo para abrirlo',
          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        Semantics(
          button: true,
          label: 'Abrir regalo',
          child: GestureDetector(
            key: const Key('cofre_abrir'),
            onTap: _abrir,
            child: AnimatedBuilder(
              animation: _vaiven,
              builder: (_, hijo) => Transform.rotate(angle: math.sin(_vaiven.value * math.pi * 2) * 0.08, child: hijo),
              child: const VentanaMarca(tam: 128, child: Icon(Icons.redeem_rounded, size: 66)),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );

    final abierto = Column(
      key: const ValueKey('abierto'),
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.4, end: 1),
          duration: const Duration(milliseconds: 600),
          curve: Curves.elasticOut,
          builder: (_, v, hijo) => Transform.scale(scale: v, child: hijo),
          child: PremioIcono(p, tam: 104),
        ),
        const SizedBox(height: 16),
        Text(p.titulo, style: t.headlineMedium, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          p.descripcion,
          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 20),
        if (usable)
          FilledButton.icon(
            key: const Key('premio_usar'),
            onPressed: () async {
              await widget.alUsar();
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.check_rounded),
            label: const Text('Usarlo ahora'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: Text(usable ? 'Luego' : '¡Listo!')),
      ],
    );

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 32, 26, 18),
        child: AnimatedSwitcher(duration: const Duration(milliseconds: 350), child: _abierto ? abierto : cerrado),
      ),
    );
  }
}

/// Tarjeta de Inicio cuando hay premios por abrir.
class PremioPendienteTarjeta extends ConsumerWidget {
  const PremioPendienteTarjeta({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumenPremiosProvider);
    if (r.porAbrir.isEmpty) return const SizedBox.shrink();
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final n = r.porAbrir.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Bloque(
        key: const Key('premio_pendiente'),
        color: k.luz,
        radio: 30,
        onTap: () => abrirCofre(context, ref, r.porAbrir.first),
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('¡Ganaste un premio!', style: t.titleLarge?.copyWith(color: k.sobreLuz)),
                  const SizedBox(height: 2),
                  Text(
                    n == 1 ? 'Tienes 1 regalo por abrir' : 'Tienes $n regalos por abrir',
                    style: t.bodyMedium?.copyWith(color: k.sobreLuz),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(
              key: const Key('premio_abrir'),
              style: FilledButton.styleFrom(backgroundColor: k.sobreLuz, foregroundColor: AppPalette.cal),
              onPressed: () => abrirCofre(context, ref, r.porAbrir.first),
              child: const Text('Abrir'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sección "Premios" de la pantalla de metas: personalizar, premios y vitrina.
class SeccionPremios extends ConsumerWidget {
  const SeccionPremios({super.key, required this.columnas});
  final int columnas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumenPremiosProvider);
    final acento = ref.watch(acentoProvider);
    final accesorio = ref.watch(accesorioVidrinProvider);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final trofeos = Premios.trofeos(r.abiertos);
    final colores = Premios.coloresDisponibles(r.abiertos);
    final accesorios = Premios.accesoriosDisponibles(r.abiertos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text('Premios', style: t.headlineMedium)),
            if (r.porAbrir.isNotEmpty)
              FilledButton.icon(
                onPressed: () => abrirCofre(context, ref, r.porAbrir.first),
                icon: const Icon(Icons.redeem_rounded),
                label: Text('Abrir (${r.porAbrir.length})'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Cumple logros y tu meta del mes para ganar colores, cosas para Vidrín y trofeos.',
          style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: columnas,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
          childAspectRatio: 0.62,
          children: [
            for (final p in Premios.catalogo)
              _PremioCelda(
                premio: p,
                estado: Premios.estado(p, r.logros, r.abiertos),
                requisito: r.logros.where((l) => l.id == p.logroId).firstOrNull?.descripcion ?? '',
                enUso: p.acento == acento || p.accesorio == accesorio,
              ),
          ],
        ),
        const SizedBox(height: 28),
        Text('Personaliza', style: t.headlineSmall),
        const SizedBox(height: 14),
        Text('Pintura de la app', style: t.titleSmall),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final a in colores)
              Semantics(
                button: true,
                selected: a == acento,
                label: a.nombre,
                excludeSemantics: true,
                child: GestureDetector(
                  key: Key('acento_${a.id}'),
                  onTap: () => ref.read(acentoProvider.notifier).cambiar(a),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CasaPintura(a.pintura, tam: 62, elegida: a == acento),
                      const SizedBox(height: 5),
                      Text(a.nombre, style: t.labelSmall?.copyWith(fontWeight: a == acento ? FontWeight.w800 : null)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Vidrín', style: t.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final a in accesorios)
              ChoiceChip(
                label: Text(a.nombre),
                selected: a == accesorio,
                onSelected: (_) => ref.read(accesorioVidrinProvider.notifier).cambiar(a),
              ),
          ],
        ),
        const SizedBox(height: 28),
        Text('Vitrina de trofeos', style: t.headlineSmall),
        const SizedBox(height: 10),
        if (trofeos.isEmpty)
          Text(
            'Cada mes que cumplas tu meta de ventas ganas un trofeo.',
            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
          )
        else
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final id in trofeos)
                SizedBox(
                  width: 84,
                  child: Column(
                    children: [
                      PremioIcono(Premios.trofeoDelMes(DateTime.now()), tam: 56),
                      const SizedBox(height: 4),
                      Text(
                        Premios.nombreTrofeo(id) ?? '',
                        textAlign: TextAlign.center,
                        style: t.labelSmall,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _PremioCelda extends ConsumerWidget {
  const _PremioCelda({required this.premio, required this.estado, required this.requisito, required this.enUso});
  final Premio premio;
  final EstadoPremio estado;
  final String requisito;
  final bool enUso;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final String texto;
    final VoidCallback? accion;
    switch (estado) {
      case EstadoPremio.bloqueado:
        texto = requisito;
        accion = null;
      case EstadoPremio.porAbrir:
        texto = '¡Ábrelo!';
        accion = () => abrirCofre(context, ref, premio);
      case EstadoPremio.abierto:
        texto = enUso ? 'En uso' : 'Toca para usar';
        accion = enUso ? null : () => usarPremio(ref, premio);
    }
    return InkWell(
      key: Key('premio_${premio.id}'),
      borderRadius: BorderRadius.circular(20),
      onTap: accion,
      child: Column(
        children: [
          PremioIcono(premio, tam: 70, bloqueado: estado == EstadoPremio.bloqueado),
          const SizedBox(height: 8),
          Text(
            premio.titulo,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.titleSmall?.copyWith(height: 1.15),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Text(
              texto,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(
                fontSize: 12,
                height: 1.2,
                color: estado == EstadoPremio.porAbrir || enUso ? c.primary : c.onSurfaceVariant,
                fontWeight: estado == EstadoPremio.porAbrir || enUso ? FontWeight.w800 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

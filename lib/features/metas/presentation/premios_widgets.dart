import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/acentos.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/glass_card.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../data/metas_provider.dart';
import '../domain/premios.dart';
import 'metas_widgets.dart';

/// Dibujo del premio: muestra de color, Vidrín con su accesorio o trofeo.
class PremioIcono extends StatelessWidget {
  const PremioIcono(this.premio, {super.key, this.tam = 56, this.bloqueado = false});
  final Premio premio;
  final double tam;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final Widget dibujo = switch (premio.tipo) {
      TipoPremio.color => Container(
        width: tam,
        height: tam,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [premio.acento!.brillante, premio.acento!.brillanteSecundario],
          ),
        ),
        child: Icon(Icons.palette_rounded, size: tam * 0.45, color: const Color(0xFF06202F)),
      ),
      TipoPremio.vidrin => VidrinAvatar(tamano: tam, flotar: false, accesorio: premio.accesorio),
      TipoPremio.trofeo => Container(
        width: tam,
        height: tam,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)]),
        ),
        child: Icon(Icons.emoji_events_rounded, size: tam * 0.55, color: const Color(0xFF7C2D12)),
      ),
    };
    if (!bloqueado) return dibujo;
    final c = Theme.of(context).colorScheme;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0.25, child: dibujo),
        Icon(Icons.lock_rounded, size: tam * 0.4, color: c.onSurfaceVariant),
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
    final k = CristalTheme.of(context);
    final p = widget.premio;
    final usable = p.tipo != TipoPremio.trofeo;

    final cerrado = Column(
      key: const ValueKey('cerrado'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('¡Ganaste un premio!', style: t.titleLarge, textAlign: TextAlign.center),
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
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  gradient: LinearGradient(colors: k.accion),
                  boxShadow: [BoxShadow(color: k.accion.last.withValues(alpha: 0.45), blurRadius: 30)],
                ),
                child: Icon(Icons.redeem_rounded, size: 64, color: k.sobreAccion),
              ),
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
        Text(p.titulo, style: t.titleLarge, textAlign: TextAlign.center),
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
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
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
    final k = CristalTheme.of(context);
    final t = Theme.of(context).textTheme;
    final n = r.porAbrir.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        key: const Key('premio_pendiente'),
        degradado: k.accion,
        onTap: () => abrirCofre(context, ref, r.porAbrir.first),
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: k.sobreAccion.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.redeem_rounded, color: k.sobreAccion, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '¡Ganaste un premio!',
                    style: t.titleMedium?.copyWith(color: k.sobreAccion, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    n == 1 ? 'Tienes 1 regalo por abrir' : 'Tienes $n regalos por abrir',
                    style: t.bodySmall?.copyWith(color: k.sobreAccion),
                  ),
                ],
              ),
            ),
            FilledButton(
              key: const Key('premio_abrir'),
              style: FilledButton.styleFrom(backgroundColor: k.sobreAccion, foregroundColor: k.accion.first),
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
            Expanded(child: Text('Premios', style: t.titleMedium)),
            if (r.porAbrir.isNotEmpty)
              FilledButton.tonalIcon(
                onPressed: () => abrirCofre(context, ref, r.porAbrir.first),
                icon: const Icon(Icons.redeem_rounded),
                label: Text('Abrir (${r.porAbrir.length})'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Cumple logros y tu meta del mes para ganar colores, cosas para Vidrín y trofeos.',
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: columnas,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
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
        const SizedBox(height: 16),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Personaliza', style: t.titleSmall),
              const SizedBox(height: 10),
              Text('Color de la app', style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in colores)
                    ChoiceChip(
                      key: Key('acento_${a.id}'),
                      avatar: CircleAvatar(backgroundColor: a.brillante, radius: 8),
                      label: Text(a.nombre),
                      selected: a == acento,
                      onSelected: (_) => ref.read(acentoProvider.notifier).cambiar(a),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Vidrín', style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final a in accesorios)
                    ChoiceChip(
                      label: Text(a.nombre),
                      selected: a == accesorio,
                      onSelected: (_) => ref.read(accesorioVidrinProvider.notifier).cambiar(a),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Vitrina de trofeos', style: t.titleMedium),
        const SizedBox(height: 8),
        if (trofeos.isEmpty)
          Text(
            'Cada mes que cumplas tu meta de ventas ganas un trofeo.',
            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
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
    return GlassCard(
      key: Key('premio_${premio.id}'),
      padding: const EdgeInsets.all(10),
      onTap: accion,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PremioIcono(premio, tam: 48, bloqueado: estado == EstadoPremio.bloqueado),
          const SizedBox(height: 6),
          Text(
            premio.titulo,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.labelLarge,
          ),
          const SizedBox(height: 2),
          Text(
            texto,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.labelSmall?.copyWith(
              color: estado == EstadoPremio.porAbrir || enUso ? c.primary : c.onSurfaceVariant,
              fontWeight: estado == EstadoPremio.porAbrir ? FontWeight.w800 : null,
            ),
          ),
        ],
      ),
    );
  }
}

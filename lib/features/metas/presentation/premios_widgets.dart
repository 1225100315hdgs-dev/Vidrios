import 'dart:math' as math;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/acentos.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/medalla.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../mas/presentation/apariencia.dart';
import '../data/metas_provider.dart';
import '../domain/premios.dart';
import 'metas_widgets.dart';

/// Dibujo del premio: la hoja de vidrio de su color, Vidrín con su accesorio o
/// el trofeo en su medalla.
class PremioIcono extends StatelessWidget {
  const PremioIcono(this.premio, {super.key, this.tam = 56, this.bloqueado = false});
  final Premio premio;
  final double tam;
  final bool bloqueado;

  @override
  Widget build(BuildContext context) {
    final dibujo = switch (premio.tipo) {
      TipoPremio.color => VidrioTinte(premio.acento!, tam: tam),
      TipoPremio.vidrin => SizedBox.square(
        dimension: tam,
        child: Center(
          child: VidrinAvatar(tamano: tam * 0.86, flotar: false, accesorio: premio.accesorio),
        ),
      ),
      TipoPremio.trofeo => Medalla(icono: Iconos.trofeo, tinte: Tinte.dorado, tam: tam),
    };
    if (!bloqueado) return dibujo;
    return Stack(
      alignment: Alignment.center,
      children: [
        Opacity(opacity: 0.32, child: dibujo),
        Icon(Iconos.candado, size: tam * 0.28, color: Showroom.of(context).tinta),
      ],
    );
  }
}

/// Aplica el premio (color o accesorio). Los trofeos solo se guardan.
Future<void> usarPremio(WidgetRef ref, Premio p) => _aplicador(ref, p)();

/// Lo mismo, pero listo para usarse después: toma de [ref] lo que necesita
/// ahora, porque la tarjeta que lo pidió puede ya no existir al tocar el botón.
Future<void> Function() _aplicador(WidgetRef ref, Premio p) {
  final acento = ref.read(acentoProvider.notifier);
  final accesorio = ref.read(accesorioVidrinProvider.notifier);
  return () async {
    if (p.acento != null) await acento.cambiar(p.acento!);
    if (p.accesorio != null) await accesorio.cambiar(p.accesorio!);
  };
}

/// Muestra el cofre; al tocarlo se abre, se guarda el premio y sale confeti.
/// Al abrirse, la tarjeta «Tienes un regalo» desaparece de Inicio: por eso
/// nada de lo que pasa después depende de ella.
Future<void> abrirCofre(BuildContext context, WidgetRef ref, Premio p) {
  final abiertos = ref.read(premiosAbiertosProvider.notifier);
  final usar = _aplicador(ref, p);
  return showDialog<void>(
    context: context,
    builder: (dialogo) => _DialogoCofre(
      premio: p,
      alAbrir: () {
        abiertos.abrir(p.id);
        lanzarConfeti(dialogo);
      },
      alUsar: usar,
    ),
  );
}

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
    final k = Showroom.of(context);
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
          style: t.bodyMedium?.copyWith(color: k.tenue),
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
              child: Medalla(icono: Iconos.regalo, tam: 148, tinte: k.tinte),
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
          style: t.bodyMedium?.copyWith(color: k.tenue),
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
            icon: const Icon(Iconos.listo),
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
    final n = r.porAbrir.length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TarjetaPendiente(
        key: const Key('premio_pendiente'),
        inicio: PremioIcono(r.porAbrir.first, tam: 46),
        titulo: '¡Ganaste un premio!',
        detalle: n == 1 ? 'Tienes 1 regalo por abrir' : 'Tienes $n regalos por abrir',
        canto: Showroom.of(context).vidrio,
        avance: 1,
        onTap: () => abrirCofre(context, ref, r.porAbrir.first),
        boton: OutlinedButton(
          key: const Key('premio_abrir'),
          onPressed: () => abrirCofre(context, ref, r.porAbrir.first),
          child: const Text('Abrir'),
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
    final k = Showroom.of(context);
    final trofeos = Premios.trofeos(r.abiertos);
    final colores = Premios.coloresDisponibles(r.abiertos);
    final accesorios = Premios.accesoriosDisponibles(r.abiertos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion(
          'Premios',
          accion: r.porAbrir.isEmpty
              ? null
              : FilledButton.icon(
                  onPressed: () => abrirCofre(context, ref, r.porAbrir.first),
                  icon: const Icon(Iconos.regalo),
                  label: Text('Abrir (${r.porAbrir.length})'),
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 2, 8, 12),
          child: Text(
            'Cumple logros y tu meta del mes para ganar colores, cosas para Vidrín y trofeos.',
            style: t.bodySmall?.copyWith(color: k.tenue),
          ),
        ),
        Hoja(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: FilasDe(
            columnas: columnas,
            hueco: 4,
            hijos: [
              for (final p in Premios.catalogo)
                _PremioCelda(
                  premio: p,
                  estado: Premios.estado(p, r.logros, r.abiertos),
                  requisito: r.logros.where((l) => l.id == p.logroId).firstOrNull?.descripcion ?? '',
                  enUso: p.acento == acento || p.accesorio == accesorio,
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const TituloSeccion('Personaliza'),
        const SizedBox(height: 10),
        Hoja(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Color del vidrio', style: t.titleSmall)),
                  Text(acento.nombre, style: t.bodySmall?.copyWith(color: k.tenue)),
                ],
              ),
              const SizedBox(height: 4),
              LayoutBuilder(
                builder: (context, caja) => FilasDe(
                  columnas: (caja.maxWidth / 62).floor().clamp(4, 13),
                  hijos: [
                    for (final a in colores)
                      MuestraAcento(
                        prefijo: 'acento',
                        acento: a,
                        seleccionado: a == acento,
                        disponible: true,
                        onTap: () => ref.read(acentoProvider.notifier).cambiar(a),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Vidrín', style: t.titleSmall),
              const SizedBox(height: 10),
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
        const SizedBox(height: 28),
        const TituloSeccion('Vitrina de trofeos'),
        const SizedBox(height: 10),
        Hoja(
          child: trofeos.isEmpty
              ? Text(
                  'Cada mes que cumplas tu meta de ventas ganas un trofeo.',
                  style: t.bodyMedium?.copyWith(color: k.tenue),
                )
              : Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final id in trofeos)
                      SizedBox(
                        width: 84,
                        child: Column(
                          children: [
                            PremioIcono(Premios.trofeoDelMes(DateTime.now()), tam: 76),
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
    final k = Showroom.of(context);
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
    final resalta = estado == EstadoPremio.porAbrir || enUso;
    return InkWell(
      key: Key('premio_${premio.id}'),
      borderRadius: BorderRadius.circular(18),
      onTap: accion,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 6, 2, 12),
        child: Column(
          children: [
            PremioIcono(premio, tam: 74, bloqueado: estado == EstadoPremio.bloqueado),
            const SizedBox(height: 6),
            Text(
              premio.titulo,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.titleSmall?.copyWith(fontSize: 13.5, height: 1.2),
            ),
            const SizedBox(height: 1),
            Text(
              texto,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: t.bodySmall?.copyWith(
                fontSize: 11.5,
                height: 1.25,
                color: resalta ? k.tinta : k.tenue,
                fontWeight: resalta ? FontWeight.w600 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

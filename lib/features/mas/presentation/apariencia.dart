import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/acentos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/cerro.dart';
import '../../../core/widgets/fachada.dart';
import '../../metas/data/metas_provider.dart';
import '../../metas/domain/premios.dart';

/// Ajustes › Apariencia: el mismo cerro de día, de noche o según el
/// teléfono, y la pintura de la app.
class SeccionApariencia extends ConsumerWidget {
  const SeccionApariencia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final modo = ref.watch(themeModeProvider);
    final acento = ref.watch(acentoProvider);
    final abiertos = ref.watch(resumenPremiosProvider).abiertos;
    final disponibles = Premios.coloresDisponibles(abiertos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          key: const Key('selector_tema'),
          children: [
            for (final m in const [ThemeMode.system, ThemeMode.light, ThemeMode.dark]) ...[
              if (m != ThemeMode.system) const SizedBox(width: 10),
              Expanded(
                child: _TarjetaModo(
                  modo: m,
                  acento: acento,
                  seleccionado: modo == m,
                  onTap: () => ref.read(themeModeProvider.notifier).cambiar(m),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Text('Automático sigue el modo de tu teléfono.', style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
        const SizedBox(height: 26),
        Text('Pinta tu fachada', style: t.titleLarge),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, caja) {
            final columnas = (caja.maxWidth / 82).floor().clamp(4, 9);
            final ancho = (caja.maxWidth - (columnas - 1) * 10) / columnas;
            // Lo que sobra del último renglón es para la invitación.
            final sobran = (columnas - Acento.values.length % columnas) % columnas;
            final resto = sobran == 0 ? caja.maxWidth : sobran * ancho + (sobran - 1) * 10;
            return Wrap(
              spacing: 10,
              runSpacing: 14,
              children: [
                for (final a in Acento.values)
                  SizedBox(
                    width: ancho,
                    child: _MuestraPintura(
                      acento: a,
                      seleccionado: a == acento,
                      disponible: disponibles.contains(a),
                      onTap: () => ref.read(acentoProvider.notifier).cambiar(a),
                    ),
                  ),
                SizedBox(
                  width: resto,
                  height: sobran == 0 ? null : ancho,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => context.push(Rutas.metas),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text('Gana más pinturas en Metas y premios', style: t.titleSmall)),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Un modo con su vista previa: el cerro real de la app en miniatura.
class _TarjetaModo extends StatelessWidget {
  const _TarjetaModo({required this.modo, required this.acento, required this.seleccionado, required this.onTap});
  final ThemeMode modo;
  final Acento acento;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final previa = switch (modo) {
      ThemeMode.light => _MiniCerro(brillo: Brightness.light, acento: acento),
      ThemeMode.dark => _MiniCerro(brillo: Brightness.dark, acento: acento),
      // Automático: mitad de día y mitad de noche.
      ThemeMode.system => Stack(
        fit: StackFit.expand,
        children: [
          _MiniCerro(brillo: Brightness.light, acento: acento),
          ClipRect(
            clipper: _MitadDerecha(),
            child: _MiniCerro(brillo: Brightness.dark, acento: acento),
          ),
        ],
      ),
    };
    return Semantics(
      button: true,
      selected: seleccionado,
      label: 'Modo ${etiquetaModo(modo)}',
      child: GestureDetector(
        key: Key('modo_${modo.name}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.all(seleccionado ? 5 : 0),
              decoration: BoxDecoration(color: c.onSurface, borderRadius: BorderRadius.circular(24)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(seleccionado ? 19 : 24),
                child: ConstrainedBox(
                  // En tableta no crece de más.
                  constraints: const BoxConstraints(maxHeight: 170),
                  child: AspectRatio(aspectRatio: 0.80, child: previa),
                ),
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etiquetaModo(modo),
                maxLines: 1,
                style: t.labelLarge?.copyWith(
                  fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w500,
                  color: seleccionado ? c.onSurface : c.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MitadDerecha extends CustomClipper<Rect> {
  @override
  Rect getClip(Size s) => Rect.fromLTRB(s.width / 2, 0, s.width, s.height);

  @override
  bool shouldReclip(_MitadDerecha old) => false;
}

/// El cerro con los colores reales del modo y de la pintura elegida.
class _MiniCerro extends StatelessWidget {
  const _MiniCerro({required this.brillo, required this.acento});
  final Brightness brillo;
  final Acento acento;

  @override
  Widget build(BuildContext context) {
    final k = FachadaTheme.desde(AppTheme.esquema(brillo, acento), acento.pintura);
    return ExcludeSemantics(
      child: ColoredBox(
        color: k.cielo,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: const Alignment(0.45, -0.72),
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(color: k.astro, shape: BoxShape.circle),
              ),
            ),
            // Se dibuja al doble y se reduce, para que quepan más casas.
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: 0.66,
                widthFactor: 1,
                child: FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: 220,
                    height: 180,
                    child: CustomPaint(
                      painter: PintorCerro(
                        progreso: 0.6,
                        semilla: 27,
                        noche: brillo == Brightness.dark,
                        luz: k.luz,
                        cielo: k.cielo,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Casita con una pintura: se toca para usarla; si aún no se gana, está
/// cerrada con candado y dice con qué logro se abre.
class _MuestraPintura extends StatelessWidget {
  const _MuestraPintura({
    required this.acento,
    required this.seleccionado,
    required this.disponible,
    required this.onTap,
  });
  final Acento acento;
  final bool seleccionado;
  final bool disponible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final premio = Premios.premioDeColor(acento);
    final pista = disponible ? acento.nombre : '${acento.nombre}: se gana con el premio "${premio?.titulo ?? ''}"';
    return Tooltip(
      message: pista,
      child: Semantics(
        button: disponible,
        selected: seleccionado,
        label: pista,
        child: InkWell(
          key: Key('color_${acento.id}'),
          onTap: disponible ? onTap : null,
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              LayoutBuilder(
                builder: (context, caja) => CasaPintura(
                  acento.pintura,
                  tam: caja.maxWidth.clamp(0, 84),
                  bloqueada: !disponible,
                  elegida: seleccionado,
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  acento.nombre,
                  maxLines: 1,
                  style: t.labelSmall?.copyWith(
                    color: disponible ? c.onSurface : c.onSurfaceVariant,
                    fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

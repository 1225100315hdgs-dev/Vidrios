import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/acentos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../metas/data/metas_provider.dart';
import '../../metas/domain/premios.dart';

/// Ajustes › Apariencia: el modo (Automático, Claro, Oscuro) con una vista
/// previa de cómo queda la app, y el color de la app.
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
        const SizedBox(height: 6),
        Text(
          'Automático sigue el modo de tu teléfono. Se recuerda en este teléfono.',
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Text('Color de la app', style: t.titleSmall)),
            Text(acento.nombre, style: t.labelLarge?.copyWith(color: c.primary)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final a in Acento.values)
              _MuestraColor(
                acento: a,
                seleccionado: a == acento,
                disponible: disponibles.contains(a),
                onTap: () => ref.read(acentoProvider.notifier).cambiar(a),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.push(Rutas.metas),
            icon: const Icon(Icons.lock_open_rounded, size: 18),
            label: const Text('Gana más colores en Metas y premios'),
          ),
        ),
      ],
    );
  }
}

/// Tarjeta de un modo con su vista previa en miniatura.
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
    final icono = switch (modo) {
      ThemeMode.system => Icons.brightness_auto_rounded,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
    };
    final previa = switch (modo) {
      ThemeMode.light => _MiniApp(brillo: Brightness.light, acento: acento),
      ThemeMode.dark => _MiniApp(brillo: Brightness.dark, acento: acento),
      // Automático: mitad clara y mitad oscura, cortadas en diagonal.
      ThemeMode.system => Stack(
        fit: StackFit.expand,
        children: [
          _MiniApp(brillo: Brightness.light, acento: acento),
          ClipPath(
            clipper: _Diagonal(),
            child: _MiniApp(brillo: Brightness.dark, acento: acento),
          ),
        ],
      ),
    };
    return Semantics(
      button: true,
      selected: seleccionado,
      label: 'Modo ${etiquetaModo(modo)}',
      child: InkWell(
        key: Key('modo_${modo.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: seleccionado ? c.primary : c.outlineVariant, width: seleccionado ? 2.5 : 1),
            color: seleccionado ? c.primary.withValues(alpha: 0.10) : null,
          ),
          child: Column(
            children: [
              // En tableta no crece de más: máximo 150 px de alto.
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 150),
                child: AspectRatio(
                  aspectRatio: 0.72,
                  child: ClipRRect(borderRadius: BorderRadius.circular(12), child: previa),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    seleccionado ? Icons.check_circle_rounded : icono,
                    size: 16,
                    color: seleccionado ? c.primary : c.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      etiquetaModo(modo),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelLarge?.copyWith(
                        color: seleccionado ? c.primary : c.onSurface,
                        fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Diagonal extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..close();

  @override
  bool shouldReclip(_Diagonal old) => false;
}

/// Pantalla de la app en miniatura con los colores reales del modo y del
/// color elegido: encabezado, dos tarjetas y el botón "+".
class _MiniApp extends StatelessWidget {
  const _MiniApp({required this.brillo, required this.acento});
  final Brightness brillo;
  final Acento acento;

  @override
  Widget build(BuildContext context) {
    final e = AppTheme.esquema(brillo, acento);
    final oscuro = brillo == Brightness.dark;
    final fondo = oscuro ? e.surface : e.surfaceContainerLow;
    final tarjeta = oscuro ? e.surfaceContainerHigh : e.surfaceContainerLowest;
    final linea = e.onSurface.withValues(alpha: 0.18);
    Widget barra(double ancho, {Color? color, double alto = 4}) => Container(
      width: ancho,
      height: alto,
      decoration: BoxDecoration(color: color ?? linea, borderRadius: BorderRadius.circular(2)),
    );
    return ExcludeSemantics(
      child: Container(
        color: fondo,
        padding: const EdgeInsets.all(6),
        child: LayoutBuilder(
          builder: (context, caja) {
            final w = caja.maxWidth;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                barra(w * 0.45, color: e.onSurface.withValues(alpha: 0.7), alto: 5),
                const SizedBox(height: 5),
                // Tarjeta principal con el degradado del color elegido.
                Container(
                  height: caja.maxHeight * 0.26,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    gradient: LinearGradient(
                      colors: oscuro ? [e.primaryContainer, e.tertiaryContainer] : [e.primary, e.tertiary],
                    ),
                  ),
                  padding: const EdgeInsets.all(5),
                  alignment: Alignment.topLeft,
                  child: barra(w * 0.4, color: Colors.white.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 5),
                for (var i = 0; i < 2; i++) ...[
                  Container(
                    height: caja.maxHeight * 0.16,
                    decoration: BoxDecoration(color: tarjeta, borderRadius: BorderRadius.circular(6)),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: (i == 0 ? e.primary : e.tertiary).withValues(alpha: 0.8),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [barra(w * 0.35), const SizedBox(height: 3), barra(w * 0.22)],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                const Spacer(),
                Center(
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [Color(0xFFFFB300), Color(0xFFFF8F00)]),
                    ),
                    child: const Icon(Icons.add_rounded, size: 12, color: Color(0xFF2B1D00)),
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

/// Círculo de un color: se toca para usarlo; si aún no se gana, lleva
/// candado y dice con qué logro se desbloquea.
class _MuestraColor extends StatelessWidget {
  const _MuestraColor({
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
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 58,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: seleccionado ? c.primary : Colors.transparent, width: 2.5),
                  ),
                  child: Opacity(
                    opacity: disponible ? 1 : 0.35,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [acento.brillante, acento.semilla],
                        ),
                      ),
                      child: seleccionado
                          ? const Icon(Icons.check_rounded, color: Colors.white)
                          : disponible
                          ? null
                          : const Icon(Icons.lock_rounded, color: Colors.white, size: 18),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  acento.nombre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelSmall?.copyWith(color: disponible ? c.onSurface : c.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

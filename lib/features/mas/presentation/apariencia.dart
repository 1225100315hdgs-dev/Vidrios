import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/acentos.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/pieza.dart';
import '../../metas/data/metas_provider.dart';
import '../../metas/domain/premios.dart';

/// Ajustes › Apariencia: la sala de día, de noche o según el teléfono, y el
/// color del vidrio.
class SeccionApariencia extends ConsumerWidget {
  const SeccionApariencia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);
    final modo = ref.watch(themeModeProvider);
    final acento = ref.watch(acentoProvider);
    final abiertos = ref.watch(resumenPremiosProvider).abiertos;
    final disponibles = Premios.coloresDisponibles(abiertos);

    return Hoja(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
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
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Text('Automático sigue el modo de tu teléfono.', style: t.bodySmall?.copyWith(color: k.tenue)),
          ),
          Divider(indent: 16, endIndent: 16, color: k.linea),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(child: Text('Color del vidrio', style: t.titleSmall?.copyWith(fontSize: 15.5))),
                Text(acento.nombre, style: t.bodySmall?.copyWith(color: k.tenue)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
            child: LayoutBuilder(
              builder: (context, caja) {
                final columnas = (caja.maxWidth / 62).floor().clamp(4, 13);
                return FilasDe(
                  columnas: columnas,
                  hijos: [
                    for (final a in Acento.values)
                      MuestraAcento(
                        acento: a,
                        seleccionado: a == acento,
                        disponible: disponibles.contains(a),
                        onTap: () => ref.read(acentoProvider.notifier).cambiar(a),
                      ),
                  ],
                );
              },
            ),
          ),
          Divider(indent: 16, endIndent: 16, color: k.linea),
          FilaMenu(
            icono: Iconos.trofeo,
            titulo: 'Gana más colores en Metas y premios',
            onTap: () => context.push(Rutas.metas),
          ),
        ],
      ),
    );
  }
}

/// Un modo con su vista previa: la sala real en miniatura.
class _TarjetaModo extends StatelessWidget {
  const _TarjetaModo({required this.modo, required this.acento, required this.seleccionado, required this.onTap});
  final ThemeMode modo;
  final Acento acento;
  final bool seleccionado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final previa = switch (modo) {
      ThemeMode.light => _MiniSala(brillo: Brightness.light, acento: acento),
      ThemeMode.dark => _MiniSala(brillo: Brightness.dark, acento: acento),
      // Automático: mitad de día y mitad de noche.
      ThemeMode.system => Stack(
        fit: StackFit.expand,
        children: [
          _MiniSala(brillo: Brightness.light, acento: acento),
          ClipRect(
            clipper: _MitadDerecha(),
            child: _MiniSala(brillo: Brightness.dark, acento: acento),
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
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: seleccionado ? k.vidrio : k.linea, width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: ConstrainedBox(
                  // En tableta no crece de más.
                  constraints: const BoxConstraints(maxHeight: 170),
                  child: AspectRatio(aspectRatio: 0.80, child: previa),
                ),
              ),
            ),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                etiquetaModo(modo),
                maxLines: 1,
                style: t.labelLarge?.copyWith(
                  fontWeight: seleccionado ? FontWeight.w600 : FontWeight.w500,
                  color: seleccionado ? k.tinta : k.tenue,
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

/// La sala con los colores reales del modo y del vidrio elegido: una pieza en
/// 3D y, abajo, una hoja con su canto.
class _MiniSala extends StatelessWidget {
  const _MiniSala({required this.brillo, required this.acento});
  final Brightness brillo;
  final Acento acento;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.desde(brillo, acento.tinte);
    return ExcludeSemantics(
      child: Theme(
        data: AppTheme.tema(brillo, acento: acento),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [k.fondoAlto, k.pagina],
              stops: const [0.2, 0.8],
            ),
          ),
          child: Column(
            children: [
              Expanded(child: PiezaCentrada('ventana2_110', parte: 0.64, luz: k.vidrio)),
              Container(
                height: 22,
                margin: const EdgeInsets.fromLTRB(9, 0, 9, 9),
                child: CustomPaint(
                  foregroundPainter: PintorCanto(color: k.vidrio, avance: 0.7, radio: 7, noche: k.noche),
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: k.hoja, borderRadius: BorderRadius.circular(7)),
                    child: Align(
                      alignment: const Alignment(-0.75, -0.15),
                      child: Container(
                        width: 26,
                        height: 4,
                        decoration: BoxDecoration(
                          color: k.tinta.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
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

/// Una hoja de vidrio de un color. Se toca para usarlo; si aún no se gana
/// lleva candado y dice con qué premio se abre.
class MuestraAcento extends StatelessWidget {
  const MuestraAcento({
    super.key,
    required this.acento,
    required this.seleccionado,
    required this.disponible,
    required this.onTap,
    this.prefijo = 'color',
  });
  final Acento acento;
  final bool seleccionado;
  final bool disponible;
  final VoidCallback onTap;

  /// Con qué empieza su llave (`color_menta`).
  final String prefijo;

  @override
  Widget build(BuildContext context) {
    final k = Showroom.of(context);
    final premio = Premios.premioDeColor(acento);
    final pista = disponible ? acento.nombre : '${acento.nombre}: se gana con el premio "${premio?.titulo ?? ''}"';
    return Tooltip(
      message: pista,
      child: Semantics(
        button: disponible,
        selected: seleccionado,
        label: pista,
        excludeSemantics: true,
        child: InkResponse(
          key: Key('${prefijo}_${acento.id}'),
          onTap: disponible ? onTap : null,
          radius: 32,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 50,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(opacity: disponible ? 1 : 0.45, child: VidrioTinte(acento, tam: 54)),
                      if (!disponible) Icon(Iconos.candado, size: 15, color: k.tinta),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: seleccionado ? 22 : 0,
                  height: 3,
                  decoration: BoxDecoration(color: k.tinta, borderRadius: BorderRadius.circular(2)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Una hoja de vidrio en 3D con el color de [acento], sin importar cuál esté
/// elegido.
class VidrioTinte extends StatelessWidget {
  const VidrioTinte(this.acento, {super.key, this.tam = 56});
  final Acento acento;
  final double tam;

  @override
  Widget build(BuildContext context) {
    final brillo = Theme.of(context).brightness;
    final propio = Showroom.desde(brillo, acento.tinte);
    final tema = Theme.of(context);
    return SizedBox.square(
      dimension: tam,
      child: Theme(
        data: tema.copyWith(
          extensions: [
            propio,
            for (final e in tema.extensions.values)
              if (e is! Showroom) e,
          ],
        ),
        child: PiezaCentrada('hoja_100', luz: propio.vidrio),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/botones.dart';
import '../../../core/widgets/importe.dart';
import '../../../core/widgets/pieza.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../metas/data/metas_provider.dart';
import '../../metas/domain/metas.dart';
import '../../metas/presentation/metas_widgets.dart';
import 'buscador_universal.dart';

/// Lo primero de Inicio: el saludo, lo vendido en el mes con su meta, las
/// piezas de la vidriería en la sala y, sobre ellas, el muelle con lo que más
/// se usa.
class EscenaInicio extends ConsumerWidget {
  const EscenaInicio({super.key, required this.nombre, required this.vendidoCentavos, required this.acciones});

  final String nombre;
  final int vendidoCentavos;

  /// Lo que va en el muelle.
  final List<Widget> acciones;

  /// Dónde empieza la escena, debajo de la barra de estado del teléfono.
  static const double _arriba = 138;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final sesion = ref.watch(sesionActualProvider);
    final meta = ref.watch(resumenMetasProvider).meta;
    final ahora = DateTime.now();
    final barra = MediaQuery.paddingOf(context).top;
    final mes = Metas.nombreMes(ahora);
    // Con meta, el número y el porcentaje salen de la misma cuenta.
    final vendido = meta.definida ? meta.vendidoCentavos : vendidoCentavos;
    return LayoutBuilder(
      builder: (context, caja) {
        final ancho = caja.maxWidth;
        // La escena se recorta a los lados en el teléfono; en tableta se ve
        // completa, a la derecha. En pantallas bajas se achica.
        final anchoImagen = [ancho * 1.42, 640.0, MediaQuery.sizeOf(context).height * 0.75].reduce(math.min);
        final altoImagen = anchoImagen / 1.3;
        final izquierda = ancho < 460 ? -ancho * 0.215 : ancho - anchoImagen * 0.96;
        final muelle = barra + _arriba + altoImagen * 0.80;
        return SizedBox(
          height: muelle + 104,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Pared del fondo: apenas más oscura que el piso.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [k.pagina, k.fondoAlto, k.pagina],
                      stops: const [0.10, 0.52, 0.92],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: izquierda,
                top: barra + _arriba,
                width: anchoImagen,
                height: altoImagen,
                child: const ImagenPieza('inicio', ajuste: BoxFit.fill),
              ),
              Positioned(
                left: 24,
                right: 12,
                top: barra + 8,
                child: Row(
                  children: [
                    Expanded(
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: 1.3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.titleMedium,
                            ),
                            Text(
                              toBeginningOfSentenceCase(DateFormat("EEEE d 'de' MMMM", 'es_MX').format(ahora)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: t.bodySmall?.copyWith(color: k.tenue),
                            ),
                          ],
                        ),
                      ),
                    ),
                    BotonIcono(
                      key: const Key('barra_buscar'),
                      icono: Iconos.buscar,
                      tooltip: 'Buscar o preguntarle a Vidrín',
                      onPressed: () => abrirBuscador(context),
                    ),
                    const SizedBox(width: 4),
                    const ThemeToggleButton(),
                  ],
                ),
              ),
              Positioned(
                left: 24,
                right: 24,
                top: barra + 74,
                child: GestureDetector(
                  key: const Key('inicio_escena'),
                  behavior: HitTestBehavior.opaque,
                  onTap: sesion.esAdmin
                      ? () => meta.definida ? context.push(Rutas.metas) : editarMeta(context, ref)
                      : null,
                  child: MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Vendido en $mes', style: t.bodyMedium?.copyWith(color: k.tenue, height: 1.2)),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Importe(
                            vendido,
                            key: const Key('inicio_vendido_mes'),
                            estilo: t.displayMedium,
                            animado: true,
                          ),
                        ),
                        const SizedBox(height: 7),
                        if (meta.definida)
                          Row(
                            children: [
                              SizedBox(
                                width: math.min(150, ancho * 0.36),
                                child: Avance(valor: meta.fraccion),
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  meta.cumplida ? 'Meta cumplida' : '${meta.porcentaje} % de tu meta',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.labelLarge?.copyWith(fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          )
                        else if (sesion.esAdmin)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Ponte una meta para este mes',
                                style: t.labelLarge?.copyWith(fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Iconos.derecha, size: 16),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: muelle,
                child: Align(
                  alignment: ancho < 600 ? Alignment.topCenter : Alignment.topRight,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Muelle(hijos: acciones)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

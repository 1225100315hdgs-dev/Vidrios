import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/fachada_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/cerro.dart';
import '../../../core/widgets/theme_toggle_button.dart';
import '../../metas/data/metas_provider.dart';
import '../../metas/domain/metas.dart';
import '../../metas/presentation/metas_widgets.dart';

/// Portada de Inicio: el saludo, lo vendido en el mes en letra de barda y el
/// cerro de casas. Cada venta enciende ventanas; con la meta cumplida, todo
/// el cerro tiene luz.
class CerroInicio extends ConsumerWidget {
  const CerroInicio({
    super.key,
    required this.nombre,
    required this.negocio,
    required this.vendidoCentavos,
    required this.avanceSinMeta,
  });

  final String nombre;
  final String negocio;
  final int vendidoCentavos;

  /// Luz del cerro mientras no hay meta (parte de cotizaciones aprobadas).
  final double avanceSinMeta;

  /// Alto debajo de la barra de estado del teléfono.
  static const double alto = 408;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = FachadaTheme.of(context);
    final t = Theme.of(context).textTheme;
    final sesion = ref.watch(sesionActualProvider);
    final meta = ref.watch(resumenMetasProvider).meta;
    final ahora = DateTime.now();
    final arriba = MediaQuery.paddingOf(context).top;
    final mes = Metas.nombreMes(ahora);
    final tinta = k.sobreCielo;
    // Con meta, el número y el porcentaje salen de la misma cuenta.
    final vendido = meta.definida ? meta.vendidoCentavos : vendidoCentavos;
    final frase = !meta.definida
        ? 'Vendido en $mes'
        : meta.cumplida
        ? 'Vendido en $mes. ¡Meta cumplida, todo el cerro encendido!'
        : 'Vendido en $mes, ${meta.porcentaje} % de tu meta';
    // Cada negocio tiene su propio cerro, siempre el mismo.
    final semilla = (sesion.negocioId ?? negocio).codeUnits.fold(11, (a, b) => (a * 31 + b) & 0xFFFF);
    return Semantics(
      container: true,
      child: Material(
        color: k.cielo,
        child: InkWell(
          key: const Key('inicio_cerro'),
          onTap: sesion.esAdmin ? () => meta.definida ? context.push(Rutas.metas) : editarMeta(context, ref) : null,
          child: SizedBox(
            height: alto + arriba,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Cerro(progreso: meta.definida ? meta.fraccion : avanceSinMeta, semilla: semilla, alto: 202),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, arriba + 8, 8, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  nombre.isEmpty ? 'Hola' : 'Hola, $nombre',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.titleMedium?.copyWith(color: tinta),
                                ),
                                Text(
                                  toBeginningOfSentenceCase(DateFormat("EEEE d 'de' MMMM", 'es_MX').format(ahora)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: t.bodyMedium?.copyWith(color: tinta),
                                ),
                              ],
                            ),
                          ),
                          const ThemeToggleButton(tam: 58),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Semantics(
                            label: Dinero.formatear(vendido),
                            excludeSemantics: true,
                            child: NumeroAnimado(
                              key: const Key('inicio_vendido_mes'),
                              valor: vendido,
                              formato: (v) => Dinero.formatear(v.round()),
                              style: t.displayLarge?.copyWith(color: tinta),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        frase,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(color: tinta, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                // La hoja de contenido asoma con sus esquinas redondas.
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: -1,
                  height: 30,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/portada.dart';
import '../../../core/widgets/fondo_app.dart';
import '../data/puntos_repositorio.dart';
import '../domain/puntos.dart';

/// Programa de puntos: clientes con más puntos y totales del negocio.
class PuntosPantalla extends ConsumerWidget {
  const PuntosPantalla({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final movs = ref.watch(movimientosPuntosProvider).value ?? const <MovimientoPuntos>[];
    final ranking = ProgramaPuntos.ranking(movs);
    final emitidos = movs.where((m) => m.puntos > 0).fold(0, (s, m) => s + m.puntos);
    final canjeados = -movs.where((m) => m.tipo == TipoMovimiento.canje).fold(0, (s, m) => s + m.puntos);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;

    final b = Theme.of(context).brightness;
    final mayor = ranking.isEmpty ? 1 : ranking.first.$3;

    return Scaffold(
      appBar: AppBar(),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(20, 0, 20, 24)),
              children: [
                Portada(
                  icono: Icons.stars_rounded,
                  pintura: Pintura.cempasuchil,
                  titulo: 'Programa de puntos',
                  subtitulo:
                      'Los clientes ganan 1 punto por cada \$20 de compra y '
                      '${ProgramaPuntos.puntosRecomendacion} por cada recomendación.',
                  datos: [
                    DatoPortada('$emitidos', 'Otorgados', icono: Icons.add_circle_rounded),
                    DatoPortada('$canjeados', 'Canjeados', icono: Icons.redeem_rounded),
                    DatoPortada('${ranking.length}', 'Clientes', icono: Icons.people_rounded),
                  ],
                ),
                const SizedBox(height: 32),
                Text('Clientes con más puntos', style: t.headlineMedium),
                const SizedBox(height: 4),
                Text(
                  'Abre un cliente para acreditar compras o canjear.',
                  style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                if (ranking.isEmpty)
                  const EstadoVacio(
                    icono: Icons.stars_rounded,
                    titulo: 'Aún no hay puntos',
                    mensaje: 'Acredita la primera compra desde la ficha de un cliente.',
                  ),
                // Cada cliente es una tira de su color: el largo son sus puntos.
                for (final (id, nombre, puntos) in ranking)
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => context.push(Rutas.puntosCliente(id)),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                              ),
                              const SizedBox(width: 12),
                              Text('$puntos pts', style: t.headlineSmall),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LayoutBuilder(
                            builder: (context, caja) => Container(
                              height: 16,
                              width: (caja.maxWidth * (puntos / mayor).clamp(0.04, 1.0)),
                              decoration: BoxDecoration(
                                color: Pintura.para(id).muro(b),
                                borderRadius: const BorderRadius.horizontal(right: Radius.circular(5)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${Dinero.formatear(ProgramaPuntos.valorCentavos(puntos))} de descuento',
                            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                          ),
                        ],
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

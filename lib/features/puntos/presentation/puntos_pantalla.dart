import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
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
    final k = CristalTheme.of(context);

    Widget dato(String titulo, String valor) => Expanded(
          child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(valor, style: t.titleLarge),
              Text(titulo, style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
            ]),
          ),
        );

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Programa de puntos')),
      body: FondoCristal(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(padding: Espacios.lista(context, const EdgeInsets.all(16)), children: [
                Row(children: [
                  dato('Puntos otorgados', '$emitidos'),
                  const SizedBox(width: 10),
                  dato('Puntos canjeados', '$canjeados'),
                ]),
                const SizedBox(height: 12),
                GlassCard(
                  child: Text(
                    'Los clientes ganan 1 punto por cada \$20 de compra y '
                    '${ProgramaPuntos.puntosRecomendacion} por cada recomendación. '
                    'Abre un cliente para acreditar compras o canjear.',
                    style: t.bodyMedium,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Clientes con más puntos', style: t.titleMedium),
                const SizedBox(height: 8),
                if (ranking.isEmpty)
                  const EstadoVacio(
                    icono: Icons.stars_rounded,
                    titulo: 'Aún no hay puntos',
                    mensaje: 'Acredita la primera compra desde la ficha de un cliente.',
                  ),
                for (var i = 0; i < ranking.length; i++)
                  EntradaEscalonada(
                    indice: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: GlassCard(
                        onTap: () => context.push(Rutas.puntosCliente(ranking[i].$1)),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(children: [
                          CircleAvatar(
                            backgroundColor: i < 3 ? k.accion.first : c.surfaceContainerHighest,
                            foregroundColor: i < 3 ? k.sobreAccion : c.onSurfaceVariant,
                            child: Text('${i + 1}'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(ranking[i].$2, style: t.titleSmall)),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Text('${ranking[i].$3} pts', style: t.titleSmall),
                            Text(Dinero.formatear(ProgramaPuntos.valorCentavos(ranking[i].$3)),
                                style: t.labelSmall?.copyWith(color: c.onSurfaceVariant)),
                          ]),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

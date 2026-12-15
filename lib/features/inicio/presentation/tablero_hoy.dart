import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/glass_card.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../agenda/domain/visita.dart';
import '../../inventario/data/inventario_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../trabajo/data/seguimiento_repositorio.dart';
import '../../trabajo/domain/seguimiento.dart';

/// Tablero del día en Inicio: visitas de hoy y trabajos en el taller.
class TableroHoy extends ConsumerWidget {
  const TableroHoy({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = DateTime.now();
    final visitas = (ref.watch(visitasProvider).value ?? const <Visita>[])
        .where((v) => v.programada && v.esDelDia(hoy))
        .toList()
      ..sort((a, b) => a.fecha.compareTo(b.fecha));
    final seguimientos = {
      for (final s in ref.watch(seguimientosProvider).value ?? const <Seguimiento>[])
        s.presupuestoId: s,
    };
    final etapas = [
      for (final p in ref.watch(presupuestosProvider).value ?? const <Presupuesto>[])
        if (p.estado == EstadoPresupuesto.aceptado) LineaTrabajo.etapaDe(p, seguimientos[p.id]),
    ];
    int cuenta(EtapaTrabajo e) => etapas.where((x) => x == e).length;
    final faltantes = (ref.watch(inventarioProvider).value ?? const [])
        .where((a) => a.porAgotarse || a.agotado)
        .length;
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final k = CristalTheme.of(context);

    Widget contador(String titulo, int n, IconData icono, VoidCallback onTap) => Expanded(
          child: GlassCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            radio: 16,
            child: Row(children: [
              Icon(icono, color: c.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: n.toDouble()),
                    duration: const Duration(milliseconds: 600),
                    builder: (_, v, _) => Text('${v.round()}', style: t.titleLarge),
                  ),
                  Text(titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.labelMedium?.copyWith(color: c.onSurfaceVariant)),
                ]),
              ),
            ]),
          ),
        );

    return Column(
      key: const Key('tablero_hoy'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hoy', style: t.titleMedium),
        const SizedBox(height: 8),
        Row(children: [
          contador('Visitas hoy', visitas.length, Icons.event_rounded,
              () => context.push(Rutas.agenda)),
          const SizedBox(width: 10),
          contador('En corte', cuenta(EtapaTrabajo.corte), Icons.content_cut_rounded,
              () => context.push(Rutas.trabajos)),
          const SizedBox(width: 10),
          contador('Por instalar', cuenta(EtapaTrabajo.aprobado) + cuenta(EtapaTrabajo.instalacion),
              Icons.handyman_rounded, () => context.push(Rutas.trabajos)),
        ]),
        if (faltantes > 0) ...[
          const SizedBox(height: 10),
          GlassCard(
            radio: 16,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            onTap: () => context.push(Rutas.inventario),
            child: Row(children: [
              Icon(Icons.inventory_2_rounded, color: k.advertencia.contenido),
              const SizedBox(width: 10),
              Expanded(child: Text('$faltantes material(es) por agotarse en el inventario')),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ],
        if (visitas.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final v in visitas.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                radio: 16,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () => context.push(Rutas.agendaVisita(v.id)),
                child: Row(children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: k.info.fondo,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Text(PlanVisitas.hora(v.fecha),
                          style: t.titleSmall?.copyWith(color: k.info.contenido)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(v.clienteNombre, style: t.titleSmall),
                      if (v.direccion.isNotEmpty)
                        Text(v.direccion,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ]),
              ),
            ),
        ],
      ],
    );
  }
}

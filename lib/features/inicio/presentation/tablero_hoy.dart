import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/hoja.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../agenda/domain/visita.dart';
import '../../inventario/data/inventario_repositorio.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../trabajo/data/seguimiento_repositorio.dart';
import '../../trabajo/domain/seguimiento.dart';

/// El día de hoy en una hoja: tres cifras (visitas, en corte, por instalar) y
/// debajo las visitas con su hora.
class TableroHoy extends ConsumerWidget {
  const TableroHoy({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = DateTime.now();
    final visitas =
        (ref.watch(visitasProvider).value ?? const <Visita>[]).where((v) => v.programada && v.esDelDia(hoy)).toList()
          ..sort((a, b) => a.fecha.compareTo(b.fecha));
    final seguimientos = {
      for (final s in ref.watch(seguimientosProvider).value ?? const <Seguimiento>[]) s.presupuestoId: s,
    };
    final etapas = [
      for (final p in ref.watch(presupuestosProvider).value ?? const <Presupuesto>[])
        if (p.estado == EstadoPresupuesto.aceptado) LineaTrabajo.etapaDe(p, seguimientos[p.id]),
    ];
    int cuenta(EtapaTrabajo e) => etapas.where((x) => x == e).length;
    final faltantes = (ref.watch(inventarioProvider).value ?? const []).where((a) => a.porAgotarse || a.agotado).length;
    final t = Theme.of(context).textTheme;
    final k = Showroom.of(context);

    Widget cifra(String titulo, int n, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(end: n.toDouble()),
                duration: const Duration(milliseconds: 600),
                builder: (_, v, _) =>
                    Text('${v.round()}', style: t.headlineLarge?.copyWith(color: n == 0 ? k.tenue : k.tinta)),
              ),
              const SizedBox(height: 2),
              Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelMedium?.copyWith(color: k.tenue),
              ),
            ],
          ),
        ),
      ),
    );
    final linea = VerticalDivider(width: 1, indent: 18, endIndent: 18, color: k.linea);
    final hoyVisitas = visitas.take(3).toList();

    return Column(
      key: const Key('tablero_hoy'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const TituloSeccion('Hoy'),
        const SizedBox(height: 10),
        Hoja(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    cifra('Visitas hoy', visitas.length, () => context.push(Rutas.agenda)),
                    linea,
                    cifra('En corte', cuenta(EtapaTrabajo.corte), () => context.push(Rutas.trabajos)),
                    linea,
                    cifra(
                      'Por instalar',
                      cuenta(EtapaTrabajo.aprobado) + cuenta(EtapaTrabajo.instalacion),
                      () => context.push(Rutas.trabajos),
                    ),
                  ],
                ),
              ),
              for (final v in hoyVisitas) ...[
                Divider(indent: 16, endIndent: 16, color: k.linea),
                ListTile(
                  onTap: () => context.push(Rutas.agendaVisita(v.id)),
                  leading: Text(PlanVisitas.hora(v.fecha), style: t.titleSmall),
                  title: Text(v.clienteNombre),
                  subtitle: v.direccion.isEmpty
                      ? null
                      : Text(v.direccion, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
                ),
              ],
              if (faltantes > 0) ...[
                Divider(indent: 16, endIndent: 16, color: k.linea),
                ListTile(
                  onTap: () => context.push(Rutas.inventario),
                  leading: Icon(Iconos.paquete, color: k.advertencia.contenido),
                  title: Text(
                    faltantes == 1
                        ? '1 material por agotarse en el inventario'
                        : '$faltantes materiales por agotarse en el inventario',
                  ),
                  trailing: Icon(Iconos.derecha, size: 18, color: k.tenue),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

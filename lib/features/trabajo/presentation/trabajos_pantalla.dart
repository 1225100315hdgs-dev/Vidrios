import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/utilidades/fechas.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_cristal.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/moderno.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../data/seguimiento_repositorio.dart';
import '../domain/seguimiento.dart';

/// Trabajos aprobados y en qué etapa van (tablero del taller).
class TrabajosPantalla extends ConsumerStatefulWidget {
  const TrabajosPantalla({super.key});

  @override
  ConsumerState<TrabajosPantalla> createState() => _TrabajosPantallaState();
}

class _TrabajosPantallaState extends ConsumerState<TrabajosPantalla> {
  /// null = en proceso (todo menos terminado).
  EtapaTrabajo? _filtro;

  @override
  Widget build(BuildContext context) {
    final presupuestos = ref.watch(presupuestosProvider);
    final seguimientos = {
      for (final s in ref.watch(seguimientosProvider).value ?? const <Seguimiento>[])
        s.presupuestoId: s,
    };
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(title: const Text('Trabajos')),
      body: FondoCristal(
        child: SafeArea(
          child: presupuestos.when(
            loading: () => const ListaEsqueleto(),
            error: (e, _) =>
                EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
            data: (todos) {
              final aprobados = [
                for (final p in todos)
                  if (p.estado == EstadoPresupuesto.aceptado)
                    (p, LineaTrabajo.etapaDe(p, seguimientos[p.id])),
              ];
              int cuenta(EtapaTrabajo e) => aprobados.where((x) => x.$2 == e).length;
              final enProceso = aprobados.where((x) => x.$2 != EtapaTrabajo.terminado).length;
              final lista = aprobados
                  .where((x) => _filtro == null
                      ? x.$2 != EtapaTrabajo.terminado
                      : x.$2 == _filtro)
                  .toList()
                ..sort((a, b) => a.$2.index != b.$2.index
                    ? a.$2.index.compareTo(b.$2.index)
                    : b.$1.fecha.compareTo(a.$1.fecha));
              final terminados = cuenta(EtapaTrabajo.terminado);
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: EncabezadoHero(
                    icono: Icons.local_shipping_rounded,
                    titulo: 'Trabajos',
                    subtitulo: 'Del corte a la instalación, con aviso al cliente',
                    datos: [
                      DatoHero('$enProceso', 'En proceso', icono: Icons.autorenew_rounded),
                      DatoHero('$terminados', 'Terminados', icono: Icons.task_alt_rounded),
                      DatoHero('${aprobados.length}', 'Aprobados', icono: Icons.thumb_up_alt_rounded),
                    ],
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    children: [
                      _chip('En proceso ($enProceso)', _filtro == null, () => setState(() => _filtro = null)),
                      for (final e in EtapaTrabajo.guardables)
                        _chip('${e.etiqueta} (${cuenta(e)})', _filtro == e,
                            () => setState(() => _filtro = e)),
                    ],
                  ),
                ),
                Expanded(
                  child: lista.isEmpty
                      ? const EstadoVacio(
                          icono: Icons.handyman_rounded,
                          titulo: 'Sin trabajos aquí',
                          mensaje: 'Los trabajos aparecen cuando el cliente aprueba la cotización.',
                        )
                      : ListView.builder(
                          padding: Espacios.lista(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
                          itemCount: lista.length,
                          itemBuilder: (_, i) {
                            final (p, etapa) = lista[i];
                            return EntradaEscalonada(
                              indice: i,
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: GlassCard(
                                  onTap: () => context.push(Rutas.presupuesto(p.id)),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      Expanded(
                                        child: Text('${p.folio} · ${p.clienteNombre}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: t.titleSmall),
                                      ),
                                      _EtapaChip(etapa),
                                    ]),
                                    const SizedBox(height: 6),
                                    Text(
                                        '${Dinero.formatear(p.totalCentavos)} · ${Fechas.corta(p.fecha)}',
                                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween(end: etapa.avance),
                                        duration: const Duration(milliseconds: 600),
                                        curve: Curves.easeOutCubic,
                                        builder: (_, v, _) =>
                                            LinearProgressIndicator(value: v, minHeight: 6),
                                      ),
                                    ),
                                  ]),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ]);
            },
          ),
        ),
      ),
    );
  }

  Widget _chip(String texto, bool sel, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(label: Text(texto), selected: sel, onSelected: (_) => onTap()),
      );
}

class _EtapaChip extends StatelessWidget {
  const _EtapaChip(this.etapa);
  final EtapaTrabajo etapa;

  @override
  Widget build(BuildContext context) {
    final k = CristalTheme.of(context);
    final tono = switch (etapa) {
      EtapaTrabajo.terminado => k.exito,
      EtapaTrabajo.instalacion || EtapaTrabajo.corte => k.advertencia,
      _ => k.info,
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: tono.fondo, borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(etapa.etiqueta,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: tono.contenido)),
      ),
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/portada.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/casa_cotizacion.dart';
import '../data/seguimiento_repositorio.dart';
import '../domain/seguimiento.dart';
import 'linea_trabajo.dart';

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
      for (final s in ref.watch(seguimientosProvider).value ?? const <Seguimiento>[]) s.presupuestoId: s,
    };
    final b = Theme.of(context).brightness;

    return Scaffold(
      appBar: AppBar(),
      body: FondoApp(
        child: SafeArea(
          top: false,
          bottom: false,
          child: presupuestos.when(
            loading: () => const ListaEsqueleto(),
            error: (e, _) => EstadoVacio(icono: Icons.cloud_off_rounded, titulo: Fallo.mensajeDe(e)),
            data: (todos) {
              final aprobados = [
                for (final p in todos)
                  if (p.estado == EstadoPresupuesto.aceptado) (p, LineaTrabajo.etapaDe(p, seguimientos[p.id])),
              ];
              int cuenta(EtapaTrabajo e) => aprobados.where((x) => x.$2 == e).length;
              final enProceso = aprobados.where((x) => x.$2 != EtapaTrabajo.terminado).length;
              final lista =
                  aprobados.where((x) => _filtro == null ? x.$2 != EtapaTrabajo.terminado : x.$2 == _filtro).toList()
                    ..sort(
                      (a, b) => a.$2.index != b.$2.index
                          ? a.$2.index.compareTo(b.$2.index)
                          : b.$1.fecha.compareTo(a.$1.fecha),
                    );
              return ListView(
                padding: Espacios.lista(context, const EdgeInsets.only(bottom: 24)),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                    child: Portada(
                      icono: Icons.local_shipping_rounded,
                      pintura: Pintura.jacaranda,
                      titulo: 'Trabajos',
                      subtitulo: 'Del corte a la instalación, con aviso al cliente',
                      datos: [
                        DatoPortada('$enProceso', 'En proceso'),
                        DatoPortada('${cuenta(EtapaTrabajo.terminado)}', 'Terminados'),
                        DatoPortada('${aprobados.length}', 'Aprobados'),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 58,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(20, 7, 12, 7),
                      children: [
                        _chip('En proceso $enProceso', _filtro == null, () => setState(() => _filtro = null)),
                        for (final e in EtapaTrabajo.guardables)
                          _chip('${e.etiqueta} ${cuenta(e)}', _filtro == e, () => setState(() => _filtro = e)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (lista.isEmpty)
                    const EstadoVacio(
                      icono: Icons.handyman_rounded,
                      titulo: 'Sin trabajos aquí',
                      mensaje: 'Los trabajos aparecen cuando el cliente aprueba la cotización.',
                    ),
                  // La calle en obra: las ventanas dicen en qué etapa va.
                  for (final (i, (p, etapa)) in lista.indexed)
                    CasaEnCalle(
                      p,
                      detras: i == 0 ? null : CasaCotizacion.pintura(lista[i - 1].$1).zoclo(b),
                      ultima: i == lista.length - 1,
                      luz: luzEtapa(etapa),
                      etiqueta: etapa.etiqueta,
                      onTap: () => context.push(Rutas.presupuesto(p.id)),
                    ),
                ],
              );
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

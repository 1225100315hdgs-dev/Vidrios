import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/errores/fallo.dart';
import '../../../core/router/rutas.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/fondo_app.dart';
import '../../../core/widgets/encabezado.dart';
import '../../pagos/data/pagos_repositorio.dart';
import '../../pagos/domain/pago.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/presentation/tarjeta_cotizacion.dart';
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
    final pasanPorEl = {
      for (final a in ref.watch(pagosTodosProvider).value ?? const <AvisoPago>[])
        if (a.entrega == Entrega.recoger) a.presupuestoId,
    };
    final seguimientos = {
      for (final s in ref.watch(seguimientosProvider).value ?? const <Seguimiento>[]) s.presupuestoId: s,
    };
    final k = Showroom.of(context);

    return Scaffold(
      appBar: AppBar(),
      body: FondoApp(
        child: SafeArea(
          top: false,
          bottom: false,
          child: presupuestos.when(
            loading: () => const ListaEsqueleto(),
            error: (e, _) => EstadoVacio(icono: Iconos.sinNube, titulo: Fallo.mensajeDe(e)),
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
                    padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 14),
                    child: Encabezado(
                      pieza: 'cancel_80',
                      titulo: 'Trabajos',
                      subtitulo: 'Del corte a la instalación, con aviso al cliente',
                      datos: [
                        Dato('$enProceso', 'En proceso'),
                        Dato('${cuenta(EtapaTrabajo.terminado)}', 'Terminados'),
                        Dato('${aprobados.length}', 'Aprobados'),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 54,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, 8, 6),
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
                      icono: Iconos.herramienta,
                      titulo: 'Sin trabajos aquí',
                      mensaje: 'Los trabajos aparecen cuando el cliente aprueba la cotización.',
                    ),
                  // El canto de cada hoja dice en qué etapa va.
                  for (final (p, etapa) in lista)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, AppTheme.hueco),
                      child: TarjetaCotizacion(
                        p,
                        tono: tonoEtapa(etapa, k),
                        avance: avanceEtapa(etapa),
                        etiqueta: etapa.nombre(recoger: pasanPorEl.contains(p.id)),
                        onTap: () => context.push(Rutas.presupuesto(p.id)),
                      ),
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

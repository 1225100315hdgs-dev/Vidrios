import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/bloque.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/widgets/fachada.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../agenda/domain/visita.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/domain/venta.dart';
import '../domain/avisos_vidrin.dart';

/// "Vidrín te avisa": tarjeta de Inicio con los avisos del día en un
/// carrusel que se desliza con el dedo (y avanza solo cada 7 s).
class AvisosVidrinTarjeta extends ConsumerStatefulWidget {
  const AvisosVidrinTarjeta({super.key});

  @override
  ConsumerState<AvisosVidrinTarjeta> createState() => _AvisosState();
}

class _AvisosState extends ConsumerState<AvisosVidrinTarjeta> {
  final _pagina = PageController();
  int _actual = 0;
  Timer? _auto;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _auto?.cancel();
    if (AnimacionesContinuas.en(context)) {
      _auto = Timer.periodic(const Duration(seconds: 7), (_) {
        if (!mounted || !_pagina.hasClients) return;
        final total = _total;
        if (total < 2) return;
        _pagina.animateToPage(
          (_actual + 1) % total,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  int _total = 0;

  @override
  void dispose() {
    _auto?.cancel();
    _pagina.dispose();
    super.dispose();
  }

  static IconData icono(TipoAviso t) => switch (t) {
    TipoAviso.visitas => Icons.event_available_rounded,
    TipoAviso.vence => Icons.alarm_rounded,
    TipoAviso.seguimiento => Icons.forum_rounded,
    TipoAviso.sinEnviar => Icons.outbox_rounded,
    TipoAviso.celebracion => Icons.celebration_rounded,
    TipoAviso.estrella => Icons.star_rounded,
    TipoAviso.consejo => Icons.lightbulb_rounded,
    TipoAviso.enOrden => Icons.check_circle_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(sesionActualProvider).esAdmin;
    final avisos = AvisosVidrin.calcular(
      presupuestos: ref.watch(presupuestosProvider).value ?? const <Presupuesto>[],
      ventas: ref.watch(ventasProvider).value ?? const <Venta>[],
      visitas: ref.watch(visitasProvider).value ?? const <Visita>[],
      ahora: DateTime.now(),
      rutaPresupuesto: Rutas.presupuesto,
      rutaAgenda: Rutas.agenda,
      rutaPresupuestos: Rutas.presupuestos,
      rutaReportes: admin ? Rutas.reportes : null,
    );
    _total = avisos.length;
    if (_actual >= avisos.length) _actual = 0;
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return Bloque(
      key: const Key('avisos_vidrin'),
      radio: 30,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            // Sin botón de acción el aviso es más corto: no deja hueco vacío.
            height: (avisos.any((a) => a.ruta != null && a.accion != null) ? 138 : 104) * Espacios.escala(context),
            child: PageView.builder(
              controller: _pagina,
              itemCount: avisos.length,
              onPageChanged: (i) => setState(() => _actual = i),
              itemBuilder: (context, i) {
                final a = avisos[i];
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const VidrinAvatar(tamano: 56, flotar: false),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleLarge),
                          const SizedBox(height: 4),
                          Text(
                            a.detalle,
                            maxLines: a.accion == null ? 3 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                          ),
                          const Spacer(),
                          if (a.ruta != null && a.accion != null)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.only(right: 12),
                              ),
                              onPressed: () =>
                                  a.ruta == Rutas.presupuestos ? context.go(a.ruta!) : context.push(a.ruta!),
                              icon: Icon(icono(a.tipo), size: 19),
                              label: Text(a.accion!),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (avisos.length > 1) ...[
            const SizedBox(height: 8),
            // Una ventana por aviso; la encendida es la que estás viendo.
            Semantics(
              label: 'Aviso ${_actual + 1} de ${avisos.length}',
              child: Row(
                children: [
                  const SizedBox(width: 72),
                  for (var i = 0; i < avisos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: PuntoLuz(
                        estado: i == _actual ? LuzVentana.encendida : LuzVentana.trazo,
                        marco: c.onSurface,
                        tam: 13,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

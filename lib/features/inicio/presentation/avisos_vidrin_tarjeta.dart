import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/cristal_theme.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/glass_card.dart';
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

  static Tono tono(TipoAviso t, CristalTheme k) => switch (t) {
    TipoAviso.vence || TipoAviso.sinEnviar => k.advertencia,
    TipoAviso.celebracion || TipoAviso.enOrden => k.exito,
    TipoAviso.estrella || TipoAviso.consejo => Tono(k.accion.first.withValues(alpha: 0.18), k.sobreAccion),
    _ => k.info,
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
    final k = CristalTheme.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;

    return GlassCard(
      key: const Key('avisos_vidrin'),
      desenfocar: true,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const VidrinAvatar(tamano: 30, flotar: false),
              const SizedBox(width: 8),
              Expanded(child: Text('Vidrín te avisa', style: t.titleMedium)),
              if (avisos.length > 1)
                Text('${_actual + 1} de ${avisos.length}', style: t.labelSmall?.copyWith(color: c.onSurfaceVariant)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            // Sin botón de acción el aviso es más corto: no deja hueco vacío.
            height: avisos.any((a) => a.ruta != null && a.accion != null) ? 118 : 88,
            child: PageView.builder(
              controller: _pagina,
              itemCount: avisos.length,
              onPageChanged: (i) => setState(() => _actual = i),
              itemBuilder: (context, i) {
                final a = avisos[i];
                final tn = tono(a.tipo, k);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: tn.fondo, borderRadius: BorderRadius.circular(14)),
                      child: Icon(icono(a.tipo), color: tn.contenido),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                          const SizedBox(height: 3),
                          Text(
                            a.detalle,
                            maxLines: a.accion == null ? 3 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                          ),
                          const Spacer(),
                          if (a.ruta != null && a.accion != null)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(0, 34),
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () =>
                                    a.ruta == Rutas.presupuestos ? context.go(a.ruta!) : context.push(a.ruta!),
                                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                                label: Text(a.accion!),
                              ),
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
            const SizedBox(height: 6),
            // Indicador de páginas: la actual se estira.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < avisos.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _actual ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _actual ? c.primary : c.outlineVariant,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

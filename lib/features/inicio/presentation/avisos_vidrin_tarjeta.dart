import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/rutas.dart';
import '../../../core/sesion/sesion.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/animaciones.dart';
import '../../../core/widgets/hoja.dart';
import '../../../core/widgets/espacios.dart';
import '../../agenda/data/visitas_repositorio.dart';
import '../../agenda/domain/visita.dart';
import '../../ia/presentation/vidrin_avatar.dart';
import '../../presupuestos/data/presupuestos_repositorio.dart';
import '../../presupuestos/domain/presupuesto.dart';
import '../../presupuestos/domain/venta.dart';
import '../../pagos/data/pagos_repositorio.dart';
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
    TipoAviso.visitas => Iconos.visitaLista,
    TipoAviso.vence => Iconos.alarma,
    TipoAviso.seguimiento => Iconos.conversacion,
    TipoAviso.sinEnviar => Iconos.enviar,
    TipoAviso.celebracion => Iconos.fiesta,
    TipoAviso.estrella => Iconos.estrellaLlena,
    TipoAviso.consejo => Iconos.idea,
    TipoAviso.enOrden => Iconos.correcto,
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
      pagosPorRevisar: (ref.watch(pagosPorRevisarProvider).value ?? const []).length,
    );
    _total = avisos.length;
    if (_actual >= avisos.length) _actual = 0;
    final k = Showroom.of(context);
    final t = Theme.of(context).textTheme;
    final escala = Espacios.escala(context);

    final visto = avisos.isEmpty ? null : avisos[_actual];

    return Hoja(
      key: const Key('avisos_vidrin'),
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const VidrinAvatar(tamano: 52, flotar: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 82 * escala,
                  child: PageView.builder(
                    controller: _pagina,
                    itemCount: avisos.length,
                    onPageChanged: (i) => setState(() => _actual = i),
                    itemBuilder: (context, i) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(avisos[i].titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: t.titleMedium),
                        const SizedBox(height: 2),
                        Flexible(
                          child: Text(
                            avisos[i].detalle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: t.bodySmall?.copyWith(color: k.tenue),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Un trazo por aviso (el largo es el que estás viendo) y qué
                // hacer con él.
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Row(
                    children: [
                      if (avisos.length > 1)
                        Semantics(
                          label: 'Aviso ${_actual + 1} de ${avisos.length}',
                          child: Row(
                            children: [
                              for (var i = 0; i < avisos.length; i++)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin: const EdgeInsets.only(right: 5),
                                  width: i == _actual ? 20 : 8,
                                  height: 3.5,
                                  decoration: BoxDecoration(
                                    color: i == _actual ? k.vidrio : k.marcado,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: visto?.ruta == null || visto?.accion == null
                              ? null
                              : TextButton.icon(
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                  ),
                                  onPressed: () => visto.ruta == Rutas.presupuestos
                                      ? context.go(visto.ruta!)
                                      : context.push(visto.ruta!),
                                  icon: Icon(icono(visto!.tipo), size: 18),
                                  label: Text(visto.accion!, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

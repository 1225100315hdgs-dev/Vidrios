import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/iconos.dart';
import '../../../core/theme/showroom.dart';
import '../../../core/widgets/acciones.dart';
import '../../../core/widgets/avance.dart';
import '../../../core/widgets/espacios.dart';
import '../../../core/router/rutas.dart';
import '../../../core/utilidades/dinero.dart';
import '../../../core/widgets/comunes.dart';
import '../../../core/widgets/encabezado.dart';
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
    final k = Showroom.of(context);
    final mayor = ranking.isEmpty ? 1 : ranking.first.$3;

    return Scaffold(
      appBar: AppBar(),
      body: FondoApp(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: Espacios.lista(context, const EdgeInsets.fromLTRB(AppTheme.margen, 0, AppTheme.margen, 24)),
              children: [
                Encabezado(
                  pieza: 'medalla',
                  titulo: 'Programa de puntos',
                  subtitulo:
                      'Los clientes ganan 1 punto por cada \$20 de compra y '
                      '${ProgramaPuntos.puntosRecomendacion} por cada recomendación.',
                  datos: [
                    Dato('$emitidos', 'Otorgados'),
                    Dato('$canjeados', 'Canjeados'),
                    Dato('${ranking.length}', 'Clientes'),
                  ],
                ),
                const SizedBox(height: 28),
                const TituloSeccion('Clientes con más puntos'),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  child: Text(
                    'Abre un cliente para acreditar compras o canjear.',
                    style: t.bodySmall?.copyWith(color: k.tenue),
                  ),
                ),
                if (ranking.isEmpty)
                  const EstadoVacio(
                    icono: Iconos.estrella,
                    titulo: 'Aún no hay puntos',
                    mensaje: 'Acredita la primera compra desde la ficha de un cliente.',
                  )
                else
                  // El largo de la línea son sus puntos, contra el que más tiene.
                  HojaFilas(
                    sangria: 16,
                    hijos: [
                      for (final (id, nombre, puntos) in ranking)
                        InkWell(
                          onTap: () => context.push(Rutas.puntosCliente(id)),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 13, 16, 15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        nombre,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: t.titleSmall?.copyWith(fontSize: 15.5),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text('$puntos pts', style: t.titleMedium),
                                  ],
                                ),
                                Text(
                                  '${Dinero.formatear(ProgramaPuntos.valorCentavos(puntos))} de descuento',
                                  style: t.bodySmall?.copyWith(color: k.tenue),
                                ),
                                const SizedBox(height: 9),
                                Avance(valor: (puntos / mayor).clamp(0.04, 1.0)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
